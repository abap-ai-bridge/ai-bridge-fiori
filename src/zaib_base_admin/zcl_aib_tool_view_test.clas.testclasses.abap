"! Does ZCL_AIB_VIEW_SETUP register a tool so that it works, and leave everything else alone?
CLASS ltcl_view_setup DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS tool
      IMPORTING field_name    TYPE string DEFAULT `Toolset`
      RETURNING VALUE(result) TYPE zcl_aib_view_setup=>ty_tool.
    METHODS status_of_tool RETURNING VALUE(result) TYPE zaib_tool-status.
    METHODS registers_new_tool FOR TESTING.
    METHODS keeps_access_point FOR TESTING.
    METHODS second_run_replaces_fields FOR TESTING.
    METHODS broken_tool_stays_draft FOR TESTING.
    METHODS keeps_tool_of_other_toolset FOR TESTING.
    METHODS keeps_tool_of_other_view FOR TESTING.
    METHODS rejects_placeholders FOR TESTING.
ENDCLASS.
CLASS ltcl_view_setup IMPLEMENTATION.
  METHOD class_setup.
    sql_environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_ACCESS' ) ( 'ZAIB_TOOLSET' ) ( 'ZAIB_ACC_TOOLSET' ) ( 'ZAIB_TOOL' ) ( 'ZAIB_TOOL_FIELD' )
      ( 'ZAIB_TOOL_TEXT' ) ( 'ZAIB_LOCK' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    sql_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    sql_environment->clear_doubles( ).
  ENDMETHOD.
  METHOD tool.
    result = VALUE #( access_id = 'TEST' toolset = 'TEST' tool_name = 'test_orders' view = 'ZI_AIB_ToolVH'
                      description = 'Test'
                      fields = VALUE #( ( field_name = field_name json_name = 'toolset' role = 'R' )
                                        ( field_name = 'ToolName' json_name = 'toolName' ) ) ).
  ENDMETHOD.
  METHOD status_of_tool.
    SELECT SINGLE FROM zaib_tool FIELDS status WHERE tool_name = 'test_orders' INTO @result.
  ENDMETHOD.
  METHOD registers_new_tool.
    cl_abap_unit_assert=>assert_char_cp( act = NEW zcl_aib_view_setup( )->write( tool( ) )
                                         exp = `test_orders is registered at access point TEST.*` ).
    cl_abap_unit_assert=>assert_equals( act = status_of_tool( ) exp = zif_aib_catalog=>status-released ).
  ENDMETHOD.
  METHOD keeps_access_point.
    INSERT zaib_access FROM @( VALUE #( access_id = 'TEST' status = 'D' calls_per_min = 5 ) ).
    cl_abap_unit_assert=>assert_char_cp( act = NEW zcl_aib_view_setup( )->write( tool( ) )
                                         exp = `*not released, nobody can call it.*` ).
    SELECT SINGLE FROM zaib_access FIELDS calls_per_min WHERE access_id = 'TEST' INTO @DATA(calls_per_min).
    cl_abap_unit_assert=>assert_equals( act = calls_per_min exp = 5 ).
  ENDMETHOD.
  METHOD second_run_replaces_fields.
    DATA(cut) = NEW zcl_aib_view_setup( ).
    cut->write( tool( ) ).
    DATA(changed) = tool( ).
    DELETE changed-fields INDEX 2.
    cut->write( changed ).
    SELECT COUNT(*) FROM zaib_tool_field WHERE tool_name = 'test_orders' INTO @DATA(count).
    cl_abap_unit_assert=>assert_equals( act = count exp = 1 ).
  ENDMETHOD.
  METHOD broken_tool_stays_draft.
    cl_abap_unit_assert=>assert_char_cp( act = NEW zcl_aib_view_setup( )->write( tool( `NoSuchField` ) )
                                         exp = `ERROR, test_orders stays a draft: *NOSUCHFIELD*` ).
    cl_abap_unit_assert=>assert_equals( act = status_of_tool( ) exp = zif_aib_catalog=>status-draft ).
  ENDMETHOD.
  METHOD keeps_tool_of_other_toolset.
    INSERT zaib_tool FROM @( VALUE #( tool_name = 'test_orders' toolset = 'OTHER' class_name = 'ZCL_AIB_TOOL_VIEW'
                                      status = 'P' ) ).
    cl_abap_unit_assert=>assert_char_cp( act = NEW zcl_aib_view_setup( )->write( tool( ) )
                                         exp = `ERROR, nothing written: *` ).
    cl_abap_unit_assert=>assert_equals( act = status_of_tool( ) exp = zif_aib_catalog=>status-deprecated ).
  ENDMETHOD.
  METHOD keeps_tool_of_other_view.
    INSERT zaib_tool FROM @( VALUE #( tool_name = 'test_orders' toolset = 'TEST' class_name = 'ZCL_AIB_TOOL_VIEW'
                                      source = 'ZC_OTHER' status = 'P' ) ).
    cl_abap_unit_assert=>assert_char_cp( act = NEW zcl_aib_view_setup( )->write( tool( ) )
                                         exp = `ERROR, nothing written: *ZC_OTHER*` ).
    cl_abap_unit_assert=>assert_equals( act = status_of_tool( ) exp = zif_aib_catalog=>status-deprecated ).
  ENDMETHOD.
  METHOD rejects_placeholders.
    DATA(changed) = tool( ).
    changed-access_id = 'TRAIN_##'.
    cl_abap_unit_assert=>assert_char_cp( act = NEW zcl_aib_view_setup( )->write( changed )
                                         exp = `ERROR, nothing written: Access point*` ).
    changed = tool( ).
    changed-tool_name = 'open_orders_##'.
    cl_abap_unit_assert=>assert_char_cp( act = NEW zcl_aib_view_setup( )->write( changed )
                                         exp = `ERROR, nothing written: Tool name*` ).
  ENDMETHOD.
ENDCLASS.
CLASS ltcl_access_control DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! Simulates a user with exactly one authorization for ZAIB_TOOL
    METHODS grant
      IMPORTING toolset  TYPE string
                activity TYPE string DEFAULT `02`.
    METHODS configured_tool RETURNING VALUE(result) TYPE REF TO zif_aib_tool.
    METHODS search
      IMPORTING args_json     TYPE string DEFAULT `{"description":"Test"}`
      RETURNING VALUE(result) TYPE zif_aib_tool=>ty_result
      RAISING   zcx_aib_tool.
    "! Control: without access control all rows of the test data arrive
    METHODS no_access_control FOR TESTING RAISING cx_static_check.
    METHODS first_toolset FOR TESTING RAISING cx_static_check.
    METHODS second_toolset FOR TESTING RAISING cx_static_check.
    METHODS no_authorization FOR TESTING RAISING cx_static_check.
    METHODS wrong_activity FOR TESTING RAISING cx_static_check.
    METHODS filter_does_not_widen FOR TESTING RAISING cx_static_check.
    METHODS range FOR TESTING RAISING cx_static_check.
    METHODS list FOR TESTING RAISING cx_static_check.
    METHODS list_escapes_quotes FOR TESTING RAISING cx_static_check.
    METHODS list_needs_values FOR TESTING.
    METHODS schema_matches_filters FOR TESTING RAISING cx_static_check.
ENDCLASS.
CLASS ltcl_access_control IMPLEMENTATION.
  METHOD class_setup.
    " The rows of ZAIB_TOOL are the data here, the tool under test takes its configuration from ZAIB_TOOL_FIELD
    cds_environment = cl_cds_test_environment=>create( i_for_entity = 'ZI_AIB_TOOLVH' ).
    sql_environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZAIB_TOOL_FIELD' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    cds_environment->destroy( ).
    sql_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    DATA rows TYPE STANDARD TABLE OF zaib_tool WITH EMPTY KEY.
    DATA fields TYPE STANDARD TABLE OF zaib_tool_field WITH EMPTY KEY.
    cds_environment->clear_doubles( ).
    cds_environment->get_access_control_double( )->disable_access_control( ).
    sql_environment->clear_doubles( ).
    rows = VALUE #( description = 'Test'
      ( tool_name = 'row_a' toolset = 'FIRST' )
      ( tool_name = 'row_b' toolset = 'FIRST' )
      ( tool_name = 'row_c' toolset = 'SECOND' ) ).
    cds_environment->insert_test_data( rows ).
    " Only now: rows written to the SQL doubles before the call above are gone after it
    fields = VALUE #( tool_name = 'test_search'
      ( pos = 1 field_name = 'DESCRIPTION' json_name = 'description' role = 'R' )
      ( pos = 2 field_name = 'TOOLNAME' json_name = 'name' role = 'O' filter_kind = 'L' )
      ( pos = 3 field_name = 'TOOLSET' json_name = 'toolset' role = 'O' filter_kind = 'R' ) ).
    INSERT zaib_tool_field FROM TABLE @fields.
  ENDMETHOD.
  METHOD teardown.
    cds_environment->get_access_control_double( )->disable_access_control( ).
  ENDMETHOD.
  METHOD grant.
    cds_environment->get_access_control_double( )->enable_access_control(
      cl_cds_test_data=>create_access_control_data( VALUE #(
        ( object = 'ZAIB_TOOL' authorizations = VALUE #( ( VALUE #(
          ( fieldname = 'ZAIB_TSET' fieldvalues = VALUE #( ( lower_value = toolset ) ) )
          ( fieldname = 'ACTVT'     fieldvalues = VALUE #( ( lower_value = activity ) ) ) ) ) ) ) ) ) ).
  ENDMETHOD.
  METHOD configured_tool.
    DATA(cut) = NEW zcl_aib_tool_view( ).
    cut->zif_aib_tool_config~configure( tool = 'test_search' source = 'ZI_AIB_TOOLVH' ).
    result = cut.
  ENDMETHOD.
  METHOD search.
    result = configured_tool( )->execute( VALUE #( args_json = args_json ) ).
  ENDMETHOD.
  METHOD no_access_control.
    cl_abap_unit_assert=>assert_equals( act = search( )-row_count exp = 3 ).
  ENDMETHOD.
  METHOD first_toolset.
    grant( `FIRST` ).
    DATA(result) = search( ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 2 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json exp = `*"row_a"*"row_b"*` ).
  ENDMETHOD.
  METHOD second_toolset.
    grant( `SECOND` ).
    DATA(result) = search( ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 1 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json exp = `*"row_c"*` ).
  ENDMETHOD.
  METHOD no_authorization.
    cds_environment->get_access_control_double( )->enable_access_control(
      cl_cds_test_data=>create_access_control_data( VALUE #( ) ) ).
    cl_abap_unit_assert=>assert_equals( act = search( )-row_count exp = 0 ).
  ENDMETHOD.
  METHOD wrong_activity.
    grant( toolset = `FIRST` activity = `03` ).
    cl_abap_unit_assert=>assert_equals( act = search( )-row_count exp = 0 ).
  ENDMETHOD.
  METHOD filter_does_not_widen.
    grant( `FIRST` ).
    DATA(result) = search( `{"description":"Test","toolsetFrom":"SECOND","toolsetTo":"SECOND"}` ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 0 ).
  ENDMETHOD.
  METHOD range.
    " Both ends belong to the range, one end is enough
    cl_abap_unit_assert=>assert_equals( exp = 2
      act = search( `{"description":"Test","toolsetFrom":"FIRST","toolsetTo":"FIRST"}` )-row_count ).
    cl_abap_unit_assert=>assert_equals( exp = 1
      act = search( `{"description":"Test","toolsetFrom":"SECOND"}` )-row_count ).
  ENDMETHOD.
  METHOD list.
    DATA(result) = search( `{"description":"Test","name":["row_a","row_c","row_x"]}` ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 2 ).
    cl_abap_unit_assert=>assert_char_cp( act = result-json exp = `*"row_a"*"row_c"*` ).
  ENDMETHOD.
  METHOD list_escapes_quotes.
    DATA(result) = search( `{"description":"Test","name":["' OR 1=1"]}` ).
    cl_abap_unit_assert=>assert_equals( act = result-row_count exp = 0 ).
  ENDMETHOD.
  METHOD list_needs_values.
    TRY.
        search( `{"description":"Test","name":[]}` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `name: list*` ).
    ENDTRY.
  ENDMETHOD.
  METHOD schema_matches_filters.
    DATA(schema) = configured_tool( )->get_definition( )-input_schema.
    NEW zcl_aib_schema( )->check(
      schema_json = schema
      args_json   = `{"description":"Test","toolsetFrom":"FIRST","name":["row_a"]}` ).
    TRY.
        NEW zcl_aib_schema( )->check( schema_json = schema args_json = `{"description":"Test","toolset":"FIRST"}` ).
        cl_abap_unit_assert=>fail( ).
      CATCH zcx_aib_tool INTO DATA(error).
        cl_abap_unit_assert=>assert_equals( act = error->get_text( ) exp = `toolset is unknown.` ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
