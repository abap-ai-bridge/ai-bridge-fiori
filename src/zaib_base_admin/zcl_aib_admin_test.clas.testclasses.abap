"! Remembers what would be recorded. Without it the tests would write into a real request.
CLASS ltd_transport DEFINITION FOR TESTING FINAL.
  PUBLIC SECTION.
    INTERFACES zif_aib_transport.
    DATA is_editable TYPE abap_bool VALUE abap_true.
    DATA is_allowed TYPE abap_bool VALUE abap_true.
    DATA error TYPE string.
    "! TABLE:number of rows; for every call
    DATA log TYPE string.
ENDCLASS.
CLASS ltd_transport IMPLEMENTATION.
  METHOD zif_aib_transport~is_editable.
    result = is_editable.
  ENDMETHOD.
  METHOD zif_aib_transport~is_allowed.
    result = is_allowed.
  ENDMETHOD.
  METHOD zif_aib_transport~record.
    IF error IS NOT INITIAL.
      RAISE EXCEPTION NEW zcx_aib_tool( message = error ).
    ENDIF.
    log = |{ log }{ table }:{ lines( rows ) };|.
    result = `TEST`.
  ENDMETHOD.
ENDCLASS.

"! From an empty configuration to a tool that answers, only with what the app offers.
"! The tables are doubles, so nothing here touches the real configuration.
CLASS ltcl_tool DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA transport TYPE REF TO ltd_transport.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS create_tool
      IMPORTING view        TYPE zaib_tool-source DEFAULT 'ZI_AIB_ToolVH'
                with_fields TYPE abap_bool DEFAULT abap_true
      PREFERRED PARAMETER view.
    METHODS edit.
    METHODS add_view_fields
      IMPORTING is_draft      TYPE abp_behv_flag
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS count_fields
      IMPORTING is_draft      TYPE abp_behv_flag
      RETURNING VALUE(result) TYPE i.
    METHODS set_role
      IMPORTING role TYPE zaib_tool_field-role.
    METHODS release.
    "! Empty if everything was saved
    METHODS commit RETURNING VALUE(result) TYPE string.
    METHODS released_tool.
    METHODS status_in_db RETURNING VALUE(result) TYPE zaib_tool-status.
    METHODS change_confirmation
      IMPORTING confirmation  TYPE zaib_tool-confirmation
      RETURNING VALUE(result) TYPE string.
    METHODS confirmation FOR TESTING.
    METHODS result_as_table FOR TESTING.
    METHODS created_tool_answers FOR TESTING RAISING zcx_aib_tool.
    METHODS starts_as_draft FOR TESTING.
    METHODS release_needs_mandatory_filter FOR TESTING.
    METHODS release_needs_access_control FOR TESTING.
    METHODS released_tool_keeps_filter FOR TESTING.
    METHODS filter_field_cannot_be_deleted FOR TESTING.
    METHODS draft_is_checked_too FOR TESTING.
    METHODS unknown_toolset FOR TESTING.
    METHODS released_tool_is_not_deleted FOR TESTING.
    METHODS deletes_draft_with_fields FOR TESTING.
    METHODS view_fields_only_once FOR TESTING.
    METHODS view_fields_only_in_draft FOR TESTING.
    METHODS records_tool_with_fields FOR TESTING.
    METHODS records_deleted_fields FOR TESTING.
    METHODS failed_recording_stops_saving FOR TESTING.
    METHODS saves_without_transports FOR TESTING.
    METHODS closed_client_is_not_changed FOR TESTING.
    "! Runs the wizard and returns all its messages
    METHODS create_from_service
      IMPORTING toolset       TYPE zaib_toolset-toolset DEFAULT 'TEST'
                service       TYPE csequence DEFAULT 'ZUI_AIB_ADMIN'
                entity        TYPE csequence OPTIONAL
      EXPORTING has_failed    TYPE abap_bool
                text          TYPE string.
    METHODS service_creates_drafts FOR TESTING.
    METHODS service_twice_changes_nothing FOR TESTING.
    METHODS service_tool_can_be_released FOR TESTING.
    METHODS service_needs_toolset FOR TESTING.
    METHODS service_unprotected_entity FOR TESTING.
    METHODS query_tool.
    METHODS query_needs_confirmation FOR TESTING.
    METHODS query_class_must_exist FOR TESTING.
    METHODS view_has_no_query_class FOR TESTING.
ENDCLASS.
CLASS ltcl_tool IMPLEMENTATION.
  METHOD class_setup.
    " RAP reads through the views, so their tables need doubles of the CDS test environment
    cds_environment = cl_cds_test_environment=>create_for_multiple_cds( VALUE #(
      ( i_for_entity = 'ZR_AIB_TOOLTP' ) ( i_for_entity = 'ZR_AIB_TOOLFIELDTP' )
      ( i_for_entity = 'ZR_AIB_TOOLSETTP' ) ) ).
    cds_environment->enable_double_redirection( ).
    sql_environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_ACCESS' ) ( 'ZAIB_ACC_TOOLSET' ) ( 'ZAIB_TOOL_TEXT' ) ( 'ZAIB_LOCK' )
      ( 'ZAIB_D_TOOL' ) ( 'ZAIB_D_FIELD' ) ( 'ZAIB_ACC_TOOL' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    sql_environment->destroy( ).
    cds_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    transport = NEW #( ).
    zcl_aib_transport=>inject( transport ).
    cds_environment->clear_doubles( ).
    sql_environment->clear_doubles( ).
    INSERT zaib_toolset FROM @( VALUE #( toolset = 'TEST' status = 'R' description = 'Test' ) ).
  ENDMETHOD.
  METHOD teardown.
    zcl_aib_transport=>inject( ).
    ROLLBACK ENTITIES.
  ENDMETHOD.
  METHOD create_tool.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool CREATE FIELDS ( toolname toolset sourceview description )
      WITH VALUE #( ( %cid = 'T' toolname = 'test_orders' toolset = 'TEST' sourceview = view description = 'Test' ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
    IF with_fields = abap_false.
      RETURN.
    ENDIF.
    TRY.
        DATA(fields) = NEW zcl_aib_tool_view( )->propose_fields( view ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>fail( error->get_text( ) ).
    ENDTRY.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool CREATE BY \_field FIELDS ( fieldname jsonname )
      WITH VALUE #( ( toolname = 'test_orders'
                      %target  = VALUE #( FOR field IN fields
                                          ( %cid      = field-field_name
                                            fieldname = field-field_name
                                            jsonname  = field-json_name ) ) ) )
      FAILED failed.
    cl_abap_unit_assert=>assert_initial( failed-field ).
  ENDMETHOD.
  METHOD edit.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool EXECUTE edit FROM VALUE #( ( %cid = 'E' toolname = 'test_orders' ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
  ENDMETHOD.
  METHOD add_view_fields.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool EXECUTE addviewfields FROM VALUE #( ( toolname = 'test_orders' %is_draft = is_draft ) )
      FAILED DATA(failed).
    result = xsdbool( failed-tool IS INITIAL AND failed-field IS INITIAL ).
  ENDMETHOD.
  METHOD count_fields.
    READ ENTITIES OF zr_aib_tooltp
      ENTITY tool BY \_field FIELDS ( fieldname )
      WITH VALUE #( ( toolname = 'test_orders' %is_draft = is_draft ) ) RESULT DATA(fields).
    result = lines( fields ).
  ENDMETHOD.
  METHOD set_role.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY field UPDATE FIELDS ( fieldrole )
      WITH VALUE #( ( toolname = 'test_orders' fieldname = 'TOOLSET' fieldrole = role ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-field ).
  ENDMETHOD.
  METHOD release.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool EXECUTE release FROM VALUE #( ( toolname = 'test_orders' ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
  ENDMETHOD.
  METHOD commit.
    COMMIT ENTITIES RESPONSE OF zr_aib_tooltp FAILED DATA(failed) REPORTED DATA(reported).
    IF failed-tool IS INITIAL AND failed-field IS INITIAL.
      RETURN.
    ENDIF.
    result = `failed`.
    LOOP AT reported-tool INTO DATA(message) WHERE %msg IS BOUND.
      result = message-%msg->if_message~get_text( ).
    ENDLOOP.
    ROLLBACK ENTITIES.
  ENDMETHOD.
  METHOD released_tool.
    create_tool( ).
    set_role( 'R' ).
    release( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
  ENDMETHOD.
  METHOD status_in_db.
    SELECT SINGLE FROM zaib_tool FIELDS status WHERE tool_name = 'test_orders' INTO @result.
  ENDMETHOD.

  METHOD change_confirmation.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool UPDATE FIELDS ( confirmation )
      WITH VALUE #( ( toolname = 'test_orders' confirmation = confirmation ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
    result = commit( ).
  ENDMETHOD.
  METHOD confirmation.
    create_tool( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    cl_abap_unit_assert=>assert_initial( change_confirmation( zif_aib_catalog=>confirmation-mandatory ) ).
    cl_abap_unit_assert=>assert_not_initial( change_confirmation( 'X' ) ).
    SELECT SINGLE FROM zaib_tool FIELDS confirmation WHERE tool_name = 'test_orders' INTO @DATA(saved).
    cl_abap_unit_assert=>assert_equals( act = saved exp = zif_aib_catalog=>confirmation-mandatory ).
  ENDMETHOD.
  METHOD result_as_table.
    create_tool( ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool UPDATE FIELDS ( resultview runmode )
      WITH VALUE #( ( toolname = 'test_orders' resultview = zif_aib_catalog=>result_view-table
                      runmode = zif_aib_catalog=>run_mode-background ) ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    SELECT SINGLE FROM zaib_tool FIELDS result_view, run_mode WHERE tool_name = 'test_orders' INTO @DATA(saved).
    cl_abap_unit_assert=>assert_equals( act = saved-result_view exp = zif_aib_catalog=>result_view-table ).
    cl_abap_unit_assert=>assert_equals( act = saved-run_mode exp = zif_aib_catalog=>run_mode-background ).
  ENDMETHOD.
  METHOD created_tool_answers.
    released_tool( ).
    INSERT zaib_access FROM @( VALUE #( access_id = 'TEST' status = 'R' langu = 'E' ) ).
    INSERT zaib_acc_toolset FROM @( VALUE #( access_id = 'TEST' toolset = 'TEST' ) ).
    DATA catalog TYPE REF TO zif_aib_catalog.
    DATA factory TYPE REF TO zif_aib_factory.
    catalog = NEW zcl_aib_catalog( ).
    factory = NEW zcl_aib_factory( ).
    DATA(entry) = catalog->read_one( access_id = 'TEST' tool = `test_orders` ).
    cl_abap_unit_assert=>assert_equals( act = entry-status exp = zif_aib_catalog=>status-released ).
    DATA(tool) = factory->create( entry ).
    cl_abap_unit_assert=>assert_char_cp( act = tool->get_definition( )-input_schema exp = `*"required":["toolset"]*` ).
    DATA(answer) = tool->execute( VALUE #( args_json = `{"toolset":"nobody"}` max_rows = 5 ) ).
    cl_abap_unit_assert=>assert_equals( act = answer-json exp = `{"rows":[],"truncated":false}` ).
  ENDMETHOD.
  METHOD starts_as_draft.
    create_tool( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    SELECT SINGLE FROM zaib_tool FIELDS status, class_name, max_rows, last_changed_by
      WHERE tool_name = 'test_orders' INTO @DATA(tool).
    cl_abap_unit_assert=>assert_equals( act = tool-status exp = zif_aib_catalog=>status-draft ).
    cl_abap_unit_assert=>assert_equals( act = tool-class_name exp = 'ZCL_AIB_TOOL_VIEW' ).
    cl_abap_unit_assert=>assert_equals( act = tool-max_rows exp = 50 ).
    cl_abap_unit_assert=>assert_equals( act = tool-last_changed_by exp = sy-uname ).
  ENDMETHOD.
  METHOD release_needs_mandatory_filter.
    create_tool( ).
    release( ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*mandatory filter*` ).
    cl_abap_unit_assert=>assert_initial( status_in_db( ) ).
  ENDMETHOD.
  METHOD release_needs_access_control.
    create_tool( 'ZAIB_TOOL_TEXT' ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY field UPDATE FIELDS ( fieldrole )
      WITH VALUE #( ( toolname = 'test_orders' fieldname = 'TOOL_NAME' fieldrole = 'R' ) ).
    release( ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*needs an access control*` ).
  ENDMETHOD.
  METHOD released_tool_keeps_filter.
    released_tool( ).
    set_role( 'O' ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*mandatory filter*` ).
  ENDMETHOD.
  METHOD filter_field_cannot_be_deleted.
    released_tool( ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY field DELETE FROM VALUE #( ( toolname = 'test_orders' fieldname = 'TOOLSET' ) ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*mandatory filter*` ).
  ENDMETHOD.
  METHOD draft_is_checked_too.
    released_tool( ).
    edit( ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY field UPDATE FIELDS ( fieldrole )
      WITH VALUE #( ( toolname = 'test_orders' fieldname = 'TOOLSET' %is_draft = '01' fieldrole = 'O' ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
    cl_abap_unit_assert=>assert_initial( failed-field ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool EXECUTE activate FROM VALUE #( ( %cid = 'A' toolname = 'test_orders' ) )
      FAILED failed.
    IF failed-tool IS INITIAL.
      cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*mandatory filter*` ).
    ENDIF.
    SELECT SINGLE FROM zaib_tool_field FIELDS role
      WHERE tool_name = 'test_orders' AND field_name = 'TOOLSET' INTO @DATA(role).
    cl_abap_unit_assert=>assert_equals( act = role exp = 'R' ).
  ENDMETHOD.
  METHOD unknown_toolset.
    DELETE FROM zaib_toolset WHERE toolset = 'TEST'.
    create_tool( ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `Toolset TEST does not exist*` ).
  ENDMETHOD.
  METHOD released_tool_is_not_deleted.
    released_tool( ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool DELETE FROM VALUE #( ( toolname = 'test_orders' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_not_initial( failed-tool ).
  ENDMETHOD.
  METHOD deletes_draft_with_fields.
    create_tool( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool DELETE FROM VALUE #( ( toolname = 'test_orders' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    SELECT COUNT(*) FROM zaib_tool_field WHERE tool_name = 'test_orders' INTO @DATA(count).
    cl_abap_unit_assert=>assert_equals( act = count exp = 0 ).
  ENDMETHOD.
  METHOD view_fields_only_once.
    create_tool( with_fields = abap_false ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    edit( ).
    cl_abap_unit_assert=>assert_true( add_view_fields( if_abap_behv=>mk-on ) ).
    DATA(before) = count_fields( if_abap_behv=>mk-on ).
    cl_abap_unit_assert=>assert_not_initial( before ).
    cl_abap_unit_assert=>assert_true( add_view_fields( if_abap_behv=>mk-on ) ).
    cl_abap_unit_assert=>assert_equals( act = count_fields( if_abap_behv=>mk-on ) exp = before ).
    " The active tool stays as it is until the draft is saved
    cl_abap_unit_assert=>assert_equals( act = count_fields( if_abap_behv=>mk-off ) exp = 0 ).
  ENDMETHOD.
  METHOD view_fields_only_in_draft.
    released_tool( ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY field DELETE FROM VALUE #( ( toolname = 'test_orders' fieldname = 'DESCRIPTION' ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-field ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    DATA(before) = count_fields( if_abap_behv=>mk-off ).
    cl_abap_unit_assert=>assert_false( add_view_fields( if_abap_behv=>mk-off ) ).
    cl_abap_unit_assert=>assert_equals( act = count_fields( if_abap_behv=>mk-off ) exp = before ).
  ENDMETHOD.
  METHOD records_tool_with_fields.
    create_tool( ).
    DATA(fields) = count_fields( '00' ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    cl_abap_unit_assert=>assert_char_cp( act = transport->log exp = |*ZAIB_TOOL:1;ZAIB_TOOL_FIELD:{ fields };*| ).
  ENDMETHOD.
  METHOD records_deleted_fields.
    create_tool( ).
    DATA(fields) = count_fields( '00' ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    transport->log = ``.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool DELETE FROM VALUE #( ( toolname = 'test_orders' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    cl_abap_unit_assert=>assert_char_cp( act = transport->log exp = |*ZAIB_TOOL:1;ZAIB_TOOL_FIELD:{ fields };*| ).
  ENDMETHOD.
  METHOD failed_recording_stops_saving.
    " Longer than the 50 characters that NEW_MESSAGE_WITH_TEXT shows
    transport->error = `Not saved: you have no open customizing request for it. Run class ZCL_AIB_NEW_REQUEST first.`.
    create_tool( ).
    cl_abap_unit_assert=>assert_equals( act = commit( ) exp = transport->error ).
    SELECT SINGLE FROM zaib_tool FIELDS @abap_true WHERE tool_name = 'test_orders' INTO @DATA(is_saved).
    cl_abap_unit_assert=>assert_initial( is_saved ).
  ENDMETHOD.
  METHOD saves_without_transports.
    transport->is_allowed = abap_false.
    create_tool( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    cl_abap_unit_assert=>assert_initial( transport->log ).
    cl_abap_unit_assert=>assert_equals( act = status_in_db( ) exp = zif_aib_catalog=>status-draft ).
  ENDMETHOD.
  METHOD closed_client_is_not_changed.
    transport->is_editable = abap_false.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool CREATE FIELDS ( toolname toolset description )
      WITH VALUE #( ( %cid = 'T' toolname = 'test_orders' toolset = 'TEST' description = 'Test' ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_not_initial( failed-tool ).
  ENDMETHOD.
  METHOD create_from_service.
    CLEAR text.
    " Without ai-bridge-fiori-onprem the service is invisible if it lies in the software component HOME
    IF zcl_aib_service_reader=>get( )->service_definition( 'ZUI_AIB_ADMIN' )->exists( ) = abap_false.
      cl_abap_unit_assert=>skip( `The XCO library for ABAP Cloud does not see ZUI_AIB_ADMIN` ).
    ENDIF.
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool EXECUTE createfromservice
      FROM VALUE #( ( %cid   = 'S'
                      %param = VALUE #( toolset           = toolset
                                        servicedefinition = service
                                        entityname        = entity
                                        %control          = VALUE #( toolset           = if_abap_behv=>mk-on
                                                                     servicedefinition = if_abap_behv=>mk-on
                                                                     entityname        = if_abap_behv=>mk-on ) ) ) )
      FAILED DATA(failed) REPORTED DATA(reported).
    has_failed = xsdbool( failed-tool IS NOT INITIAL ).
    LOOP AT reported-tool INTO DATA(message) WHERE %msg IS BOUND.
      text = |{ text }{ message-%msg->if_message~get_text( ) };|.
    ENDLOOP.
  ENDMETHOD.
  METHOD service_creates_drafts.
    create_from_service( IMPORTING has_failed = DATA(has_failed) text = DATA(text) ).
    cl_abap_unit_assert=>assert_false( act = has_failed msg = text ).
    " The value helps of the service are open to everybody
    cl_abap_unit_assert=>assert_char_cp( act = text exp = `*Cannot be released, no access control with ##MANDATORY*` ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    SELECT SINGLE FROM zaib_tool FIELDS toolset, class_name, source, status, max_rows
      WHERE tool_name = 'test_object_lock' INTO @DATA(tool).
    cl_abap_unit_assert=>assert_equals( act = tool-toolset exp = 'TEST' ).
    cl_abap_unit_assert=>assert_equals( act = tool-class_name exp = 'ZCL_AIB_TOOL_VIEW' ).
    cl_abap_unit_assert=>assert_equals( act = tool-source exp = 'ZC_AIB_LOCKTP' ).
    cl_abap_unit_assert=>assert_equals( act = tool-status exp = zif_aib_catalog=>status-draft ).
    cl_abap_unit_assert=>assert_equals( act = tool-max_rows exp = 50 ).
  ENDMETHOD.
  METHOD service_twice_changes_nothing.
    create_from_service( entity = `Field` ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    create_from_service( EXPORTING entity = `Field` IMPORTING has_failed = DATA(has_failed) text = DATA(text) ).
    cl_abap_unit_assert=>assert_true( has_failed ).
    cl_abap_unit_assert=>assert_char_cp( act = text exp = `*exists already: Field*` ).
  ENDMETHOD.
  METHOD service_tool_can_be_released.
    create_from_service( entity = `Field` ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool EXECUTE release FROM VALUE #( ( toolname = 'test_field' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
  ENDMETHOD.
  METHOD query_tool.
    create_tool( ).
    set_role( 'R' ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool UPDATE FIELDS ( classname )
      WITH VALUE #( ( toolname = 'test_orders' classname = zcl_aib_tool_query=>class_name ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
  ENDMETHOD.
  METHOD query_needs_confirmation.
    query_tool( ).
    release( ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `Confirm the query class of*` ).
  ENDMETHOD.
  METHOD query_class_must_exist.
    " The source of the test tool is a view, so there is no class that could be confirmed
    query_tool( ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool EXECUTE confirmqueryclass
      FROM VALUE #( ( toolname = 'test_orders'
                      %param   = VALUE #( queryclass           = 'ZCL_AIB_NONE'
                                          checksauthorizations = abap_true
                                          onlyreads            = abap_true
                                          %control             = VALUE #( queryclass           = if_abap_behv=>mk-on
                                                                          checksauthorizations = if_abap_behv=>mk-on
                                                                          onlyreads            = if_abap_behv=>mk-on ) ) ) )
      FAILED DATA(failed) REPORTED DATA(reported).
    cl_abap_unit_assert=>assert_not_initial( failed-tool ).
    cl_abap_unit_assert=>assert_char_cp( act = reported-tool[ 1 ]-%msg->if_message~get_text( )
                                         exp = `No query class found*` ).
  ENDMETHOD.
  METHOD view_has_no_query_class.
    cl_abap_unit_assert=>assert_initial( zcl_aib_service_reader=>get( )->query_class( 'ZI_AIB_ToolVH' ) ).
    cl_abap_unit_assert=>assert_initial( zcl_aib_service_reader=>get( )->query_class( 'ZAIB_NOT_THERE' ) ).
  ENDMETHOD.
  METHOD service_needs_toolset.
    create_from_service( EXPORTING toolset = 'NONE' IMPORTING has_failed = DATA(has_failed) text = DATA(text) ).
    cl_abap_unit_assert=>assert_true( has_failed ).
    cl_abap_unit_assert=>assert_char_cp( act = text exp = `*does not exist*` ).
  ENDMETHOD.
  METHOD service_unprotected_entity.
    create_from_service( EXPORTING entity = `StatusHelp` IMPORTING has_failed = DATA(has_failed) text = DATA(text) ).
    cl_abap_unit_assert=>assert_false( act = has_failed msg = text ).
    cl_abap_unit_assert=>assert_char_cp( act = text exp = `*Cannot be released*##MANDATORY: StatusHelp*` ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    MODIFY ENTITIES OF zr_aib_tooltp
      ENTITY tool EXECUTE release FROM VALUE #( ( toolname = 'test_status_help' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-tool ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*needs an access control*` ).
  ENDMETHOD.
ENDCLASS.

"! Reads the real service definition of the maintenance app
CLASS ltcl_service_tools DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    METHODS propose
      IMPORTING entity        TYPE csequence
      RETURNING VALUE(result) TYPE zcl_aib_service_tools=>ty_proposal
      RAISING   zcx_aib_tool.
    METHODS names FOR TESTING.
    METHODS keys_are_filters FOR TESTING RAISING zcx_aib_tool.
    METHODS names_and_labels FOR TESTING RAISING zcx_aib_tool.
    METHODS finds_entity_by_view FOR TESTING RAISING zcx_aib_tool.
    METHODS unprotected_view FOR TESTING RAISING zcx_aib_tool.
    METHODS custom_entity FOR TESTING RAISING zcx_aib_tool.
    METHODS unknown_service FOR TESTING.
    METHODS unknown_entity FOR TESTING.
ENDCLASS.
CLASS ltcl_service_tools IMPLEMENTATION.
  METHOD propose.
    " Without ai-bridge-fiori-onprem the service is invisible if it lies in the software component HOME
    IF zcl_aib_service_reader=>get( )->service_definition( 'ZUI_AIB_ADMIN' )->exists( ) = abap_false.
      cl_abap_unit_assert=>skip( `The XCO library for ABAP Cloud does not see ZUI_AIB_ADMIN` ).
    ENDIF.
    DATA(proposals) = NEW zcl_aib_service_tools( )->propose( service = `ZUI_AIB_ADMIN` entity = entity prefix = `TEST` ).
    cl_abap_unit_assert=>assert_equals( act = lines( proposals ) exp = 1 ).
    result = proposals[ 1 ].
  ENDMETHOD.
  METHOD names.
    DATA(cut) = NEW zcl_aib_service_tools( ).
    cl_abap_unit_assert=>assert_equals( act = cut->tool_name( prefix = `DEMO` entity = `SalesOrderItem` )
                                        exp = `demo_sales_order_item` ).
    cl_abap_unit_assert=>assert_equals( act = cut->tool_name( prefix = `my-Shop_` entity = `ZC_Item` )
                                        exp = `my_shop_zc_item` ).
    cl_abap_unit_assert=>assert_equals( act = cut->json_name( `SalesOrder` ) exp = `salesOrder` ).
    cl_abap_unit_assert=>assert_equals( act = cut->json_name( `ID` ) exp = `id` ).
    cl_abap_unit_assert=>assert_equals( act = cut->json_name( `x` ) exp = `x` ).
    cl_abap_unit_assert=>assert_equals( act = cut->words( `TravelID` ) exp = `Travel ID` ).
    cl_abap_unit_assert=>assert_equals( act = cut->words( `BPCustomerName` ) exp = `BP Customer Name` ).
    cl_abap_unit_assert=>assert_initial( cut->words( `CUSTOMER` ) ).
  ENDMETHOD.
  METHOD keys_are_filters.
    DATA(fields) = propose( `Field` )-fields.
    cl_abap_unit_assert=>assert_equals( act = fields[ field_name = 'TOOLNAME' ]-role exp = 'R' ).
    cl_abap_unit_assert=>assert_equals( act = fields[ field_name = 'FIELDNAME' ]-role exp = 'O' ).
    cl_abap_unit_assert=>assert_initial( fields[ field_name = 'JSONNAME' ]-role ).
  ENDMETHOD.
  METHOD names_and_labels.
    DATA(proposal) = propose( `Toolset` ).
    cl_abap_unit_assert=>assert_initial( proposal-problem ).
    cl_abap_unit_assert=>assert_equals( act = proposal-tool_name exp = 'test_toolset' ).
    cl_abap_unit_assert=>assert_equals( act = proposal-description exp = 'Reads Toolset by toolset' ).
    DATA(field) = proposal-fields[ field_name = 'LASTCHANGEDBY' ].
    cl_abap_unit_assert=>assert_equals( act = field-json_name exp = 'lastChangedBy' ).
    cl_abap_unit_assert=>assert_not_initial( field-text ).
  ENDMETHOD.
  METHOD finds_entity_by_view.
    cl_abap_unit_assert=>assert_equals( act = propose( `zc_aib_locktp` )-entity exp = `ObjectLock` ).
  ENDMETHOD.
  METHOD unprotected_view.
    DATA(proposal) = propose( `StatusHelp` ).
    cl_abap_unit_assert=>assert_initial( proposal-problem ).
    cl_abap_unit_assert=>assert_char_cp( act = proposal-warning exp = `*##MANDATORY*` ).
    cl_abap_unit_assert=>assert_not_initial( proposal-fields ).
  ENDMETHOD.
  METHOD custom_entity.
    DATA(proposal) = propose( `ToolSourceHelp` ).
    cl_abap_unit_assert=>assert_initial( proposal-problem ).
    cl_abap_unit_assert=>assert_equals( act = proposal-class_name exp = zcl_aib_tool_query=>class_name ).
    cl_abap_unit_assert=>assert_char_cp( act = proposal-warning exp = `*ZCL_AIB_SOURCE_HELP*` ).
    cl_abap_unit_assert=>assert_equals( act = proposal-fields[ field_name = 'SOURCENAME' ]-role exp = 'R' ).
  ENDMETHOD.
  METHOD unknown_service.
    TRY.
        NEW zcl_aib_service_tools( )->propose( service = `ZUI_AIB_NONE` prefix = `TEST` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*not found*` ).
    ENDTRY.
  ENDMETHOD.
  METHOD unknown_entity.
    TRY.
        propose( `Nothing` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*has no entity*` ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_toolset DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA transport TYPE REF TO ltd_transport.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS create
      IMPORTING toolset       TYPE zaib_toolset-toolset
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS creates_and_releases FOR TESTING.
    METHODS lower_case_is_rejected FOR TESTING.
    METHODS used_toolset_is_not_deleted FOR TESTING.
    METHODS save_log_level
      IMPORTING log_sap       TYPE zaib_toolset-log_sap
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS saves_log_level FOR TESTING.
    METHODS switch_protection_on
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS protection_needs_all_fields FOR TESTING.
ENDCLASS.
CLASS ltcl_toolset IMPLEMENTATION.
  METHOD class_setup.
    cds_environment = cl_cds_test_environment=>create( i_for_entity = 'ZR_AIB_TOOLSETTP' ).
    cds_environment->enable_double_redirection( ).
    sql_environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_TOOL' ) ( 'ZAIB_TOOL_FIELD' ) ( 'ZAIB_D_TOOLSET' ) ( 'ZAIB_ACC_TOOLSET' )
      ( 'ZAIB_SKILL' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    sql_environment->destroy( ).
    cds_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    transport = NEW #( ).
    zcl_aib_transport=>inject( transport ).
    cds_environment->clear_doubles( ).
    sql_environment->clear_doubles( ).
  ENDMETHOD.
  METHOD teardown.
    zcl_aib_transport=>inject( ).
    ROLLBACK ENTITIES.
  ENDMETHOD.
  METHOD create.
    MODIFY ENTITIES OF zr_aib_toolsettp
      ENTITY toolset CREATE FIELDS ( toolset description )
      WITH VALUE #( ( %cid = 'S' toolset = toolset description = 'Test' ) )
      ENTITY toolset EXECUTE release FROM VALUE #( ( %cid_ref = 'S' ) ).
    COMMIT ENTITIES RESPONSE OF zr_aib_toolsettp FAILED DATA(failed).
    result = xsdbool( failed-toolset IS INITIAL ).
  ENDMETHOD.
  METHOD creates_and_releases.
    cl_abap_unit_assert=>assert_true( create( 'TEST' ) ).
    SELECT SINGLE FROM zaib_toolset FIELDS status WHERE toolset = 'TEST' INTO @DATA(status).
    cl_abap_unit_assert=>assert_equals( act = status exp = zif_aib_catalog=>status-released ).
  ENDMETHOD.
  METHOD lower_case_is_rejected.
    cl_abap_unit_assert=>assert_false( create( 'Test' ) ).
  ENDMETHOD.
  METHOD save_log_level.
    MODIFY ENTITIES OF zr_aib_toolsettp
      ENTITY toolset UPDATE FIELDS ( logsap logedge )
      WITH VALUE #( ( toolset = 'TEST' logsap = log_sap logedge = 'F' ) ).
    COMMIT ENTITIES RESPONSE OF zr_aib_toolsettp FAILED DATA(failed).
    result = xsdbool( failed-toolset IS INITIAL ).
  ENDMETHOD.
  METHOD saves_log_level.
    cl_abap_unit_assert=>assert_true( create( 'TEST' ) ).
    cl_abap_unit_assert=>assert_true( save_log_level( zif_aib_catalog=>log_level-short ) ).
    SELECT SINGLE FROM zaib_toolset FIELDS log_sap, log_edge WHERE toolset = 'TEST' INTO @DATA(saved).
    cl_abap_unit_assert=>assert_equals( act = saved-log_sap exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = saved-log_edge exp = 'F' ).
    cl_abap_unit_assert=>assert_false( save_log_level( 'X' ) ).
  ENDMETHOD.
  METHOD switch_protection_on.
    MODIFY ENTITIES OF zr_aib_toolsettp
      ENTITY toolset UPDATE FIELDS ( isprotected )
      WITH VALUE #( ( toolset = 'TEST' isprotected = abap_true ) ).
    COMMIT ENTITIES RESPONSE OF zr_aib_toolsettp FAILED DATA(failed).
    result = xsdbool( failed-toolset IS INITIAL ).
  ENDMETHOD.
  METHOD protection_needs_all_fields.
    cl_abap_unit_assert=>assert_true( create( 'TEST' ) ).
    SELECT SINGLE FROM zaib_toolset FIELDS is_protected WHERE toolset = 'TEST' INTO @DATA(is_protected).
    cl_abap_unit_assert=>assert_equals( act = is_protected exp = abap_false ).
    INSERT zaib_tool FROM @( VALUE #( tool_name = 'test_orders' toolset = 'TEST' status = 'R'
                                      class_name = 'ZCL_AIB_TOOL_VIEW' source = 'ZR_AIB_TOOLTP' ) ).
    INSERT zaib_tool_field FROM @( VALUE #( tool_name = 'test_orders' field_name = 'TOOLSET' json_name = 'toolset'
                                            role = 'R' ) ).
    cl_abap_unit_assert=>assert_false( switch_protection_on( ) ).
    ROLLBACK ENTITIES.
    UPDATE zaib_tool_field SET protection = 'P', protection_type = 'TOOLSET' WHERE tool_name = 'test_orders'.
    cl_abap_unit_assert=>assert_true( switch_protection_on( ) ).
    SELECT SINGLE FROM zaib_toolset FIELDS is_protected WHERE toolset = 'TEST' INTO @is_protected.
    cl_abap_unit_assert=>assert_equals( act = is_protected exp = abap_true ).
  ENDMETHOD.
  METHOD used_toolset_is_not_deleted.
    INSERT zaib_toolset FROM @( VALUE #( toolset = 'TEST' status = 'D' description = 'Test' ) ).
    INSERT zaib_toolset FROM @( VALUE #( toolset = 'EMPTY' status = 'D' description = 'Test' ) ).
    INSERT zaib_toolset FROM @( VALUE #( toolset = 'ASSIGNED' status = 'D' description = 'Test' ) ).
    INSERT zaib_acc_toolset FROM @( VALUE #( access_id = 'TEST' toolset = 'ASSIGNED' ) ).
    INSERT zaib_tool FROM @( VALUE #( tool_name = 'test_orders' toolset = 'TEST' ) ).
    INSERT zaib_toolset FROM @( VALUE #( toolset = 'SKILL' status = 'D' description = 'Test' ) ).
    INSERT zaib_skill FROM @( VALUE #( skill_name = 'check-orders' toolset = 'SKILL' ) ).
    MODIFY ENTITIES OF zr_aib_toolsettp
      ENTITY toolset DELETE FROM VALUE #( ( toolset = 'SKILL' ) ) FAILED DATA(skill_failed).
    cl_abap_unit_assert=>assert_not_initial( skill_failed-toolset ).
    MODIFY ENTITIES OF zr_aib_toolsettp
      ENTITY toolset DELETE FROM VALUE #( ( toolset = 'TEST' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_not_initial( failed-toolset ).
    MODIFY ENTITIES OF zr_aib_toolsettp
      ENTITY toolset DELETE FROM VALUE #( ( toolset = 'ASSIGNED' ) ) FAILED failed.
    cl_abap_unit_assert=>assert_not_initial( failed-toolset ).
    MODIFY ENTITIES OF zr_aib_toolsettp
      ENTITY toolset DELETE FROM VALUE #( ( toolset = 'EMPTY' ) ) FAILED failed.
    cl_abap_unit_assert=>assert_initial( failed-toolset ).
  ENDMETHOD.
ENDCLASS.

"! The tester needs ZAIB_TOOL with activity 02 for all toolsets
CLASS ltcl_skill DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA transport TYPE REF TO ltd_transport.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS create
      IMPORTING name          TYPE zaib_skill-skill_name DEFAULT 'check-orders'
                toolset       TYPE zaib_skill-toolset DEFAULT 'TEST'
                text          TYPE string DEFAULT `# Steps`
                with_release  TYPE abap_bool DEFAULT abap_true
      RETURNING VALUE(result) TYPE abap_bool.
    METHODS creates_and_releases FOR TESTING.
    METHODS refuses_wrong_values FOR TESTING.
    METHODS draft_may_have_gaps FOR TESTING.
    METHODS released_skill_is_not_deleted FOR TESTING.
ENDCLASS.
CLASS ltcl_skill IMPLEMENTATION.
  METHOD class_setup.
    cds_environment = cl_cds_test_environment=>create( i_for_entity = 'ZR_AIB_SKILLTP' ).
    cds_environment->enable_double_redirection( ).
    sql_environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_TOOLSET' ) ( 'ZAIB_D_SKILL' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    sql_environment->destroy( ).
    cds_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    transport = NEW #( ).
    zcl_aib_transport=>inject( transport ).
    cds_environment->clear_doubles( ).
    sql_environment->clear_doubles( ).
    INSERT zaib_toolset FROM @( VALUE #( toolset = 'TEST' status = 'R' description = 'Test' ) ).
  ENDMETHOD.
  METHOD teardown.
    zcl_aib_transport=>inject( ).
    ROLLBACK ENTITIES.
  ENDMETHOD.
  METHOD create.
    MODIFY ENTITIES OF zr_aib_skilltp
      ENTITY skill CREATE FIELDS ( skillname toolset description skilltext )
      WITH VALUE #( ( %cid = 'S' skillname = name toolset = toolset description = 'Test' skilltext = text ) ).
    IF with_release = abap_true.
      MODIFY ENTITIES OF zr_aib_skilltp
        ENTITY skill EXECUTE release FROM VALUE #( ( skillname = name ) ).
    ENDIF.
    COMMIT ENTITIES RESPONSE OF zr_aib_skilltp FAILED DATA(failed).
    result = xsdbool( failed-skill IS INITIAL ).
    IF result = abap_false.
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.
  METHOD creates_and_releases.
    cl_abap_unit_assert=>assert_true( create( ) ).
    SELECT SINGLE FROM zaib_skill FIELDS status, toolset, body WHERE skill_name = 'check-orders' INTO @DATA(saved).
    cl_abap_unit_assert=>assert_equals( act = saved-status exp = zif_aib_catalog=>status-released ).
    cl_abap_unit_assert=>assert_equals( act = saved-toolset exp = 'TEST' ).
    cl_abap_unit_assert=>assert_equals( act = saved-body exp = `# Steps` ).
    cl_abap_unit_assert=>assert_char_cp( act = transport->log exp = '*ZAIB_SKILL:1;*' ).
  ENDMETHOD.
  METHOD refuses_wrong_values.
    cl_abap_unit_assert=>assert_false( create( name = 'Check_Orders' ) ).
    cl_abap_unit_assert=>assert_false( create( toolset = 'MISSING' ) ).
    cl_abap_unit_assert=>assert_false( create( text = `` ) ).
  ENDMETHOD.
  METHOD draft_may_have_gaps.
    cl_abap_unit_assert=>assert_true( create( text = `` with_release = abap_false ) ).
  ENDMETHOD.
  METHOD released_skill_is_not_deleted.
    create( ).
    MODIFY ENTITIES OF zr_aib_skilltp
      ENTITY skill DELETE FROM VALUE #( ( skillname = 'check-orders' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_not_initial( failed-skill ).
  ENDMETHOD.
ENDCLASS.

"! From an empty configuration to an access point the catalog knows. The tester needs ZAIB_ACC and ZAIB_TOOL
"! with activity 02 for all names.
CLASS ltcl_access DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA transport TYPE REF TO ltd_transport.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS create
      IMPORTING access_id TYPE zaib_access-access_id DEFAULT 'TEST'
                kind      TYPE zaib_access-kind DEFAULT ' '
                may_write TYPE abap_bool DEFAULT abap_false.
    METHODS add_toolset
      IMPORTING toolset TYPE zaib_toolset-toolset DEFAULT 'TEST'.
    METHODS add_tool
      IMPORTING tool_name TYPE zaib_tool-tool_name DEFAULT 'test_orders'.
    METHODS release.
    "! Empty if everything was saved
    METHODS commit RETURNING VALUE(result) TYPE string.
    METHODS tools_in_catalog RETURNING VALUE(result) TYPE i.
    METHODS starts_as_draft FOR TESTING.
    METHODS released_server_offers_tools FOR TESTING.
    METHODS released_process_offers_tools FOR TESTING.
    METHODS lower_case_is_rejected FOR TESTING.
    METHODS unknown_toolset FOR TESTING.
    METHODS server_without_single_tools FOR TESTING.
    METHODS process_without_toolsets FOR TESTING.
    METHODS process_does_not_write FOR TESTING.
    METHODS kind_stays FOR TESTING.
    METHODS set_log_level
      IMPORTING log_sap TYPE zaib_access-log_sap.
    METHODS log_level_reaches_catalog FOR TESTING.
    METHODS unknown_log_level FOR TESTING.
    METHODS released_is_not_deleted FOR TESTING.
    METHODS deletes_draft_with_toolsets FOR TESTING.
ENDCLASS.
CLASS ltcl_access IMPLEMENTATION.
  METHOD class_setup.
    cds_environment = cl_cds_test_environment=>create_for_multiple_cds( VALUE #(
      ( i_for_entity = 'ZR_AIB_ACCESSTP' ) ( i_for_entity = 'ZR_AIB_ACCESSTOOLSETTP' )
      ( i_for_entity = 'ZR_AIB_ACCESSTOOLTP' ) ) ).
    cds_environment->enable_double_redirection( ).
    sql_environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_TOOLSET' ) ( 'ZAIB_TOOL' ) ( 'ZAIB_TOOL_TEXT' ) ( 'ZAIB_LOCK' )
      ( 'ZAIB_D_ACCESS' ) ( 'ZAIB_D_ACCSET' ) ( 'ZAIB_D_ACCTOOL' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    sql_environment->destroy( ).
    cds_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    transport = NEW #( ).
    zcl_aib_transport=>inject( transport ).
    cds_environment->clear_doubles( ).
    sql_environment->clear_doubles( ).
    INSERT zaib_toolset FROM @( VALUE #( toolset = 'TEST' status = 'R' description = 'Test' ) ).
    INSERT zaib_tool FROM @( VALUE #( tool_name = 'test_orders' toolset = 'TEST' status = 'R' ) ).
  ENDMETHOD.
  METHOD teardown.
    zcl_aib_transport=>inject( ).
    ROLLBACK ENTITIES.
  ENDMETHOD.
  METHOD create.
    MODIFY ENTITIES OF zr_aib_accesstp
      ENTITY access CREATE FIELDS ( accessid kind maywrite description )
      WITH VALUE #( ( %cid = 'A' accessid = access_id kind = kind maywrite = may_write description = 'Test' ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-access ).
  ENDMETHOD.
  METHOD add_toolset.
    MODIFY ENTITIES OF zr_aib_accesstp
      ENTITY access CREATE BY \_toolset FIELDS ( toolset )
      WITH VALUE #( ( accessid = 'TEST' %target = VALUE #( ( %cid = 'S' toolset = toolset ) ) ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-assignedtoolset ).
  ENDMETHOD.
  METHOD add_tool.
    MODIFY ENTITIES OF zr_aib_accesstp
      ENTITY access CREATE BY \_tool FIELDS ( toolname isenabled )
      WITH VALUE #( ( accessid = 'TEST' %target = VALUE #( ( %cid = 'T' toolname = tool_name isenabled = abap_true ) ) ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-assignedtool ).
  ENDMETHOD.
  METHOD release.
    MODIFY ENTITIES OF zr_aib_accesstp
      ENTITY access EXECUTE release FROM VALUE #( ( accessid = 'TEST' ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-access ).
  ENDMETHOD.
  METHOD commit.
    COMMIT ENTITIES RESPONSE OF zr_aib_accesstp FAILED DATA(failed) REPORTED DATA(reported).
    IF failed-access IS INITIAL AND failed-assignedtoolset IS INITIAL AND failed-assignedtool IS INITIAL.
      RETURN.
    ENDIF.
    result = `failed`.
    LOOP AT reported-access INTO DATA(message) WHERE %msg IS BOUND.
      result = message-%msg->if_message~get_text( ).
    ENDLOOP.
    ROLLBACK ENTITIES.
  ENDMETHOD.
  METHOD tools_in_catalog.
    DATA catalog TYPE REF TO zif_aib_catalog.
    catalog = NEW zcl_aib_catalog( ).
    DATA(entries) = catalog->read_all( 'TEST' ).
    DELETE entries WHERE access_status <> zif_aib_catalog=>status-released OR is_off = abap_true.
    result = lines( entries ).
  ENDMETHOD.

  METHOD starts_as_draft.
    create( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    SELECT SINGLE FROM zaib_access FIELDS status, langu, calls_per_min, last_changed_by
      WHERE access_id = 'TEST' INTO @DATA(access).
    cl_abap_unit_assert=>assert_equals( act = access-status exp = zif_aib_catalog=>status-draft ).
    cl_abap_unit_assert=>assert_equals( act = access-langu exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = access-calls_per_min exp = 30 ).
    cl_abap_unit_assert=>assert_equals( act = access-last_changed_by exp = sy-uname ).
  ENDMETHOD.
  METHOD released_server_offers_tools.
    create( ).
    add_toolset( ).
    release( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    cl_abap_unit_assert=>assert_equals( act = tools_in_catalog( ) exp = 1 ).
  ENDMETHOD.
  METHOD released_process_offers_tools.
    create( kind = 'P' ).
    add_tool( ).
    release( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    cl_abap_unit_assert=>assert_equals( act = tools_in_catalog( ) exp = 1 ).
  ENDMETHOD.
  METHOD lower_case_is_rejected.
    create( access_id = 'Test' ).
    cl_abap_unit_assert=>assert_not_initial( commit( ) ).
  ENDMETHOD.
  METHOD unknown_toolset.
    create( ).
    add_toolset( 'MISSING' ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `Toolset MISSING does not exist*` ).
  ENDMETHOD.
  METHOD server_without_single_tools.
    create( ).
    add_tool( ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*through toolsets*` ).
  ENDMETHOD.
  METHOD process_without_toolsets.
    create( kind = 'P' ).
    add_toolset( ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*single tools*` ).
  ENDMETHOD.
  METHOD process_does_not_write.
    create( kind = 'P' may_write = abap_true ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*only reads*` ).
  ENDMETHOD.
  METHOD set_log_level.
    MODIFY ENTITIES OF zr_aib_accesstp
      ENTITY access UPDATE FIELDS ( logsap ) WITH VALUE #( ( accessid = 'TEST' logsap = log_sap ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-access ).
  ENDMETHOD.
  METHOD log_level_reaches_catalog.
    DATA catalog TYPE REF TO zif_aib_catalog.
    catalog = NEW zcl_aib_catalog( ).
    create( ).
    add_toolset( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    cl_abap_unit_assert=>assert_equals( act = catalog->read_one( access_id = 'TEST' tool = `test_orders` )-log_sap
                                        exp = zif_aib_catalog=>log_level-full ).
    set_log_level( zif_aib_catalog=>log_level-none ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    cl_abap_unit_assert=>assert_equals( act = catalog->read_one( access_id = 'TEST' tool = `test_orders` )-log_sap
                                        exp = zif_aib_catalog=>log_level-none ).
  ENDMETHOD.
  METHOD unknown_log_level.
    create( ).
    set_log_level( 'X' ).
    cl_abap_unit_assert=>assert_char_cp( act = commit( ) exp = `*log must be*` ).
  ENDMETHOD.
  METHOD kind_stays.
    create( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    MODIFY ENTITIES OF zr_aib_accesstp
      ENTITY access UPDATE FIELDS ( kind ) WITH VALUE #( ( accessid = 'TEST' kind = 'P' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_not_initial( failed-access ).
  ENDMETHOD.
  METHOD released_is_not_deleted.
    create( ).
    release( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    MODIFY ENTITIES OF zr_aib_accesstp
      ENTITY access DELETE FROM VALUE #( ( accessid = 'TEST' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_not_initial( failed-access ).
  ENDMETHOD.
  METHOD deletes_draft_with_toolsets.
    create( ).
    add_toolset( ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    MODIFY ENTITIES OF zr_aib_accesstp
      ENTITY access DELETE FROM VALUE #( ( accessid = 'TEST' ) ) FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-access ).
    cl_abap_unit_assert=>assert_initial( commit( ) ).
    SELECT COUNT(*) FROM zaib_acc_toolset WHERE access_id = 'TEST' INTO @DATA(count).
    cl_abap_unit_assert=>assert_equals( act = count exp = 0 ).
  ENDMETHOD.
ENDCLASS.

"! The tester needs ZAIB_LOCK with activities 05 and 95 for all names
CLASS ltcl_lock DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! Empty if everything was saved
    METHODS lock
      IMPORTING kind          TYPE zaib_lock-object_kind
                name          TYPE zaib_lock-object_name
                reason        TYPE zaib_lock-reason DEFAULT 'Test'
      RETURNING VALUE(result) TYPE string.
    METHODS tool_is_locked RETURNING VALUE(result) TYPE abap_bool.
    METHODS tool_name_in_any_case FOR TESTING.
    METHODS toolset_locks_its_tools FOR TESTING.
    METHODS access_point FOR TESTING.
    METHODS unknown_object FOR TESTING.
    METHODS unknown_kind FOR TESTING.
    METHODS reason_is_mandatory FOR TESTING.
    METHODS only_once FOR TESTING.
    METHODS unlock FOR TESTING.
ENDCLASS.
CLASS ltcl_lock IMPLEMENTATION.
  METHOD class_setup.
    cds_environment = cl_cds_test_environment=>create( i_for_entity = 'ZR_AIB_LOCKTP' ).
    cds_environment->enable_double_redirection( ).
    sql_environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_ACCESS' ) ( 'ZAIB_ACC_TOOLSET' ) ( 'ZAIB_ACC_TOOL' ) ( 'ZAIB_TOOLSET' ) ( 'ZAIB_TOOL' )
      ( 'ZAIB_TOOL_TEXT' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    sql_environment->destroy( ).
    cds_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    cds_environment->clear_doubles( ).
    sql_environment->clear_doubles( ).
    INSERT zaib_access FROM @( VALUE #( access_id = 'TEST' status = 'R' ) ).
    INSERT zaib_toolset FROM @( VALUE #( toolset = 'TEST' status = 'R' ) ).
    INSERT zaib_acc_toolset FROM @( VALUE #( access_id = 'TEST' toolset = 'TEST' ) ).
    INSERT zaib_tool FROM @( VALUE #( tool_name = 'test_orders' toolset = 'TEST' status = 'R' ) ).
  ENDMETHOD.
  METHOD teardown.
    ROLLBACK ENTITIES.
  ENDMETHOD.
  METHOD lock.
    MODIFY ENTITIES OF zr_aib_locktp
      ENTITY objectlock EXECUTE setlock
      FROM VALUE #( ( %cid = 'L' %param = VALUE #( objectkind = kind objectname = name reason = reason ) ) )
      FAILED DATA(failed) REPORTED DATA(reported).
    IF failed-objectlock IS INITIAL.
      COMMIT ENTITIES RESPONSE OF zr_aib_locktp FAILED DATA(commit_failed).
      result = COND #( WHEN commit_failed-objectlock IS NOT INITIAL THEN `failed` ).
      RETURN.
    ENDIF.
    result = `failed`.
    LOOP AT reported-objectlock INTO DATA(message) WHERE %msg IS BOUND.
      result = message-%msg->if_message~get_text( ).
    ENDLOOP.
  ENDMETHOD.
  METHOD tool_is_locked.
    DATA catalog TYPE REF TO zif_aib_catalog.
    catalog = NEW zcl_aib_catalog( ).
    result = catalog->read_one( access_id = 'TEST' tool = `test_orders` )-is_locked.
  ENDMETHOD.

  METHOD tool_name_in_any_case.
    cl_abap_unit_assert=>assert_false( tool_is_locked( ) ).
    cl_abap_unit_assert=>assert_initial( lock( kind = 'T' name = 'TEST_ORDERS' ) ).
    cl_abap_unit_assert=>assert_true( tool_is_locked( ) ).
    SELECT SINGLE FROM zaib_lock FIELDS locked_by, locked_at WHERE object_name = 'test_orders' INTO @DATA(row).
    cl_abap_unit_assert=>assert_equals( act = row-locked_by exp = sy-uname ).
    cl_abap_unit_assert=>assert_not_initial( row-locked_at ).
  ENDMETHOD.
  METHOD toolset_locks_its_tools.
    cl_abap_unit_assert=>assert_initial( lock( kind = 'S' name = 'test' ) ).
    cl_abap_unit_assert=>assert_true( tool_is_locked( ) ).
  ENDMETHOD.
  METHOD access_point.
    cl_abap_unit_assert=>assert_initial( lock( kind = 'A' name = 'TEST' ) ).
    cl_abap_unit_assert=>assert_true( tool_is_locked( ) ).
  ENDMETHOD.
  METHOD unknown_object.
    cl_abap_unit_assert=>assert_char_cp( act = lock( kind = 'T' name = 'tset_orders' ) exp = `*does not exist*` ).
  ENDMETHOD.
  METHOD unknown_kind.
    cl_abap_unit_assert=>assert_not_initial( lock( kind = 'X' name = 'TEST' ) ).
  ENDMETHOD.
  METHOD reason_is_mandatory.
    cl_abap_unit_assert=>assert_char_cp( act = lock( kind = 'T' name = 'test_orders' reason = '' ) exp = `*mandatory*` ).
  ENDMETHOD.
  METHOD only_once.
    cl_abap_unit_assert=>assert_initial( lock( kind = 'T' name = 'test_orders' ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lock( kind = 'T' name = 'test_orders' ) exp = `*already locked*` ).
  ENDMETHOD.
  METHOD unlock.
    cl_abap_unit_assert=>assert_initial( lock( kind = 'T' name = 'test_orders' ) ).
    MODIFY ENTITIES OF zr_aib_locktp
      ENTITY objectlock EXECUTE removelock FROM VALUE #( ( objectkind = 'T' objectname = 'test_orders' ) )
      FAILED DATA(failed).
    cl_abap_unit_assert=>assert_initial( failed-objectlock ).
    COMMIT ENTITIES RESPONSE OF zr_aib_locktp FAILED DATA(commit_failed).
    cl_abap_unit_assert=>assert_initial( commit_failed-objectlock ).
    cl_abap_unit_assert=>assert_false( tool_is_locked( ) ).
  ENDMETHOD.
ENDCLASS.

"! Request of the value help: sources of one handler class, two rows per page
CLASS ltd_help_request DEFINITION FOR TESTING FINAL.
  PUBLIC SECTION.
    INTERFACES if_rap_query_request PARTIALLY IMPLEMENTED.
    INTERFACES if_rap_query_filter PARTIALLY IMPLEMENTED.
    INTERFACES if_rap_query_paging PARTIALLY IMPLEMENTED.
    INTERFACES if_rap_query_response PARTIALLY IMPLEMENTED.
    DATA names TYPE string_table READ-ONLY.
    DATA total TYPE i READ-ONLY.
    METHODS constructor
      IMPORTING class_name TYPE csequence
                descending TYPE abap_bool.
  PRIVATE SECTION.
    DATA class_name TYPE string.
    DATA descending TYPE abap_bool.
ENDCLASS.
CLASS ltd_help_request IMPLEMENTATION.
  METHOD constructor.
    me->class_name = class_name.
    me->descending = descending.
  ENDMETHOD.
  METHOD if_rap_query_request~is_data_requested.
    rv_is_requested = abap_true.
  ENDMETHOD.
  METHOD if_rap_query_request~is_total_numb_of_rec_requested.
    rv_is_requested = abap_true.
  ENDMETHOD.
  METHOD if_rap_query_request~get_filter.
    ro_filter = me.
  ENDMETHOD.
  METHOD if_rap_query_request~get_paging.
    ro_paging = me.
  ENDMETHOD.
  METHOD if_rap_query_request~get_search_expression.
    CLEAR rv_search_expression.
  ENDMETHOD.
  METHOD if_rap_query_request~get_sort_elements.
    rt_sort_elements = VALUE #( ( element_name = `SOURCENAME` descending = descending ) ).
  ENDMETHOD.
  METHOD if_rap_query_filter~get_as_ranges.
    rt_ranges = VALUE #( ( name  = `CLASSNAME`
                           range = VALUE #( ( sign = 'I' option = 'EQ' low = class_name ) ) ) ).
  ENDMETHOD.
  METHOD if_rap_query_paging~get_offset.
    rv_offset = 0.
  ENDMETHOD.
  METHOD if_rap_query_paging~get_page_size.
    rv_page_size = 2.
  ENDMETHOD.
  METHOD if_rap_query_response~set_data.
    DATA rows TYPE STANDARD TABLE OF zi_aib_toolsourcevh WITH EMPTY KEY.
    rows = CORRESPONDING #( it_data ).
    names = VALUE #( FOR row IN rows ( CONV string( row-sourcename ) ) ).
  ENDMETHOD.
  METHOD if_rap_query_response~set_total_number_of_records.
    total = iv_total_number_of_records.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_source_help DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    METHODS sorts_and_pages FOR TESTING RAISING cx_rap_query_prov_not_impl cx_rap_query_provider.
    METHODS own_views_without_search FOR TESTING RAISING cx_rap_query_prov_not_impl cx_rap_query_provider.
    METHODS finds_tool_classes FOR TESTING.
    METHODS finds_own_view FOR TESTING.
ENDCLASS.
CLASS ltcl_source_help IMPLEMENTATION.
  METHOD own_views_without_search.
    DATA(request) = NEW ltd_help_request( class_name = 'ZCL_AIB_TOOL_VIEW' descending = abap_false ).
    NEW zcl_aib_source_help( )->if_rap_query_provider~select( io_request = request io_response = request ).
    LOOP AT request->names INTO DATA(name).
      cl_abap_unit_assert=>assert_true( act = xsdbool( name CP 'Z*' OR name CP 'Y*' ) msg = name ).
    ENDLOOP.
  ENDMETHOD.
  METHOD sorts_and_pages.
    DATA tools TYPE STANDARD TABLE OF zaib_tool WITH EMPTY KEY.
    IF zcl_aib_admin=>may_maintain( ) = abap_false.
      RETURN. " the value help shows nothing without this right
    ENDIF.
    DATA(sql_environment) = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZAIB_TOOL' ) ) ).
    tools = VALUE #( class_name = 'ZCL_AIB_T_OWN' ( tool_name = 't_a' source = 'A_CHECK' )
                                                  ( tool_name = 't_b' source = 'B_CHECK' )
                                                  ( tool_name = 't_c' source = 'C_CHECK' ) ).
    sql_environment->insert_test_data( tools ).
    DATA(request) = NEW ltd_help_request( class_name = 'ZCL_AIB_T_OWN' descending = abap_true ).
    TRY.
        NEW zcl_aib_source_help( )->if_rap_query_provider~select( io_request = request io_response = request ).
      CLEANUP.
        sql_environment->destroy( ).
    ENDTRY.
    sql_environment->destroy( ).
    cl_abap_unit_assert=>assert_equals( act = request->names exp = VALUE string_table( ( `C_CHECK` ) ( `B_CHECK` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = request->total exp = 3 ).
  ENDMETHOD.
  METHOD finds_tool_classes.
    DATA(code) = concat_lines_of( sep = |\n| table = VALUE string_table(
      ( `"! CLASS lcl_comment DEFINITION INHERITING FROM zcl_aib_tool.` )
      ( `CLASS lcl_rules DEFINITION FINAL.` )
      ( `CLASS lcl_base DEFINITION ABSTRACT INHERITING FROM zcl_aib_tool.` )
      ( `CLASS lcl_invoice_check DEFINITION DEFERRED.` )
      ( `class lcl_invoice_check definition final` )
      ( `  inheriting from zcl_aib_tool.` )
      ( `CLASS lcl_invoice_check IMPLEMENTATION.` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = NEW zcl_aib_source_help( )->tool_keys( code )
                                        exp = VALUE string_table( ( `INVOICE_CHECK` ) ) ).
  ENDMETHOD.
  METHOD finds_own_view.
    " Without ai-bridge-fiori-onprem the views are invisible if they lie in the software component HOME
    IF zcl_aib_service_reader=>get( )->service_definition( 'ZUI_AIB_ADMIN' )->exists( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(views) = zcl_aib_service_reader=>get( )->entity_names(
      custom_entities = abap_false
      names           = VALUE #( ( sign = 'I' option = 'CP' low = 'ZI_AIB_TOOL*' ) )
      max_rows        = 100 ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( views[ name = 'ZI_AIB_TOOLVH' ] ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( views[ name = 'ZI_AIB_TOOLSOURCEVH' ] ) ) ).
    DATA(entities) = zcl_aib_service_reader=>get( )->entity_names(
      custom_entities = abap_true
      names           = VALUE #( ( sign = 'I' option = 'CP' low = 'ZI_AIB_TOOL*' ) )
      max_rows        = 100 ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( entities[ name = 'ZI_AIB_TOOLSOURCEVH' ] ) ) ).
  ENDMETHOD.
ENDCLASS.
