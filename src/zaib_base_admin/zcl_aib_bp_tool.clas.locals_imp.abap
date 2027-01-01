CLASS lhc_tool DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    TYPES tt_key TYPE TABLE FOR READ IMPORT zr_aib_tooltp\\tool.
    TYPES tt_tool TYPE TABLE FOR READ RESULT zr_aib_tooltp\\tool.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested FOR tool RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested FOR tool RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested FOR tool RESULT result.
    METHODS precheck_create FOR PRECHECK IMPORTING entities FOR CREATE tool.
    METHODS precheck_update FOR PRECHECK IMPORTING entities FOR UPDATE tool.
    METHODS release FOR MODIFY IMPORTING keys FOR ACTION tool~release RESULT result.
    METHODS deprecate FOR MODIFY IMPORTING keys FOR ACTION tool~deprecate RESULT result.
    METHODS withdraw FOR MODIFY IMPORTING keys FOR ACTION tool~withdraw RESULT result.
    METHODS back_to_draft FOR MODIFY IMPORTING keys FOR ACTION tool~backtodraft RESULT result.
    METHODS add_view_fields FOR MODIFY IMPORTING keys FOR ACTION tool~addviewfields RESULT result.
    METHODS set_defaults FOR DETERMINE ON MODIFY IMPORTING keys FOR tool~setdefaults.
    METHODS validate_tool FOR VALIDATE ON SAVE IMPORTING keys FOR tool~validatetool.
    METHODS record_changes FOR VALIDATE ON SAVE IMPORTING keys FOR tool~recordchanges.
    METHODS set_status
      IMPORTING keys          TYPE tt_key
                status        TYPE zaib_tool-status
      RETURNING VALUE(result) TYPE tt_tool.
    METHODS check
      IMPORTING tool   TYPE zaib_tool
                fields TYPE zcl_aib_tool_view=>tt_config
      RAISING   zcx_aib_tool.
ENDCLASS.
CLASS lhc_tool IMPLEMENTATION.
  METHOD get_global_authorizations.
    DATA(allowed) = COND #( WHEN zcl_aib_admin=>may_maintain( ) = abap_true
                             AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_TOOL' ) = abap_true
                            THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    result = VALUE #( %create = allowed %update = allowed %delete = allowed %action-edit = allowed ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool FIELDS ( toolset ) WITH CORRESPONDING #( keys ) RESULT DATA(tools).
    LOOP AT tools INTO DATA(tool).
      DATA(allowed) = COND #( WHEN zcl_aib_admin=>may_maintain( tool-toolset ) = abap_true
                               AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_TOOL' ) = abap_true
                              THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky = tool-%tky %update = allowed %delete = allowed %action-edit = allowed ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool FIELDS ( status ) WITH CORRESPONDING #( keys ) RESULT DATA(tools).
    LOOP AT tools INTO DATA(tool).
      " The assignment would stay and give a new tool of the same name to the process at once
      SELECT SINGLE FROM zaib_acc_tool FIELDS @abap_true WHERE tool_name = @tool-toolname INTO @DATA(is_assigned).
      IF sy-subrc <> 0.
        is_assigned = abap_false.
      ENDIF.
      APPEND VALUE #(
        LET s = tool-status status = zif_aib_catalog=>status
            on = if_abap_behv=>fc-o-enabled off = if_abap_behv=>fc-o-disabled IN
        %tky                = tool-%tky
        " The name of a released tool stays taken: roles and clients still know it
        %delete             = COND #( WHEN s = status-draft AND is_assigned = abap_false THEN on ELSE off )
        %action-release     = COND #( WHEN s = status-released THEN off ELSE on )
        %action-deprecate   = COND #( WHEN s = status-released THEN on ELSE off )
        %action-withdraw    = COND #( WHEN s = status-released OR s = status-deprecated THEN on ELSE off )
        %action-backtodraft = COND #( WHEN s = status-draft THEN off ELSE on )
        " On the active tool the new fields would be offered to the AI at once, without a look at them
        %action-addviewfields = COND #( WHEN tool-%is_draft = if_abap_behv=>mk-on THEN on ELSE off ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_create.
    LOOP AT entities INTO DATA(entity) WHERE toolset IS NOT INITIAL.
      IF zcl_aib_admin=>may_maintain( entity-toolset ) = abap_false.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-tool.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %element-toolset = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_admin=>not_allowed( entity-toolset ) ) )
          TO reported-tool.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_update.
    LOOP AT entities INTO DATA(entity) WHERE %control-toolset = if_abap_behv=>mk-on AND toolset IS NOT INITIAL.
      IF zcl_aib_admin=>may_maintain( entity-toolset ) = abap_false.
        APPEND VALUE #( %tky = entity-%tky %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-tool.
        APPEND VALUE #( %tky = entity-%tky %element-toolset = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_admin=>not_allowed( entity-toolset ) ) )
          TO reported-tool.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD release.
    result = VALUE #( FOR tool IN set_status( keys = CORRESPONDING #( keys ) status = zif_aib_catalog=>status-released )
                      ( %tky = tool-%tky %param = tool ) ).
  ENDMETHOD.

  METHOD deprecate.
    result = VALUE #( FOR tool IN set_status( keys = CORRESPONDING #( keys ) status = zif_aib_catalog=>status-deprecated )
                      ( %tky = tool-%tky %param = tool ) ).
  ENDMETHOD.

  METHOD withdraw.
    result = VALUE #( FOR tool IN set_status( keys = CORRESPONDING #( keys ) status = zif_aib_catalog=>status-removed )
                      ( %tky = tool-%tky %param = tool ) ).
  ENDMETHOD.

  METHOD back_to_draft.
    result = VALUE #( FOR tool IN set_status( keys = CORRESPONDING #( keys ) status = zif_aib_catalog=>status-draft )
                      ( %tky = tool-%tky %param = tool ) ).
  ENDMETHOD.

  METHOD set_status.
    MODIFY ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool UPDATE FIELDS ( status ) WITH VALUE #( FOR key IN keys ( %tky = key-%tky status = status ) ).
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool ALL FIELDS WITH CORRESPONDING #( keys ) RESULT result.
  ENDMETHOD.

  METHOD add_view_fields.
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(tools)
      ENTITY tool BY \_field FIELDS ( fieldname fieldposition ) WITH CORRESPONDING #( keys ) RESULT DATA(fields).
    LOOP AT tools INTO DATA(tool).
      TRY.
          DATA(proposal) = NEW zcl_aib_tool_view( )->propose_fields( tool-sourceview ).
        CATCH zcx_aib_tool INTO DATA(error).
          APPEND VALUE #( %tky = tool-%tky ) TO failed-tool.
          APPEND VALUE #( %tky = tool-%tky %element-sourceview = if_abap_behv=>mk-on
                          %msg = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-tool.
          CONTINUE.
      ENDTRY.
      DATA(last_position) = 0.
      LOOP AT fields INTO DATA(field) WHERE toolname = tool-toolname AND %is_draft = tool-%is_draft.
        last_position = nmax( val1 = last_position val2 = field-fieldposition ).
        DELETE proposal WHERE field_name = to_upper( field-fieldname ).
      ENDLOOP.
      MODIFY ENTITIES OF zr_aib_tooltp IN LOCAL MODE
        ENTITY tool CREATE BY \_field FIELDS ( fieldname fieldposition jsonname )
        WITH VALUE #( ( %tky    = tool-%tky
                        %target = VALUE #( FOR new_field IN proposal INDEX INTO index
                                           ( %cid          = new_field-field_name
                                             %is_draft     = tool-%is_draft
                                             fieldname     = new_field-field_name
                                             fieldposition = last_position + 10 * index
                                             jsonname      = new_field-json_name ) ) ) )
        REPORTED DATA(create_reported) FAILED DATA(create_failed).
      APPEND LINES OF create_reported-field TO reported-field.
      APPEND LINES OF create_failed-field TO failed-field.
      APPEND VALUE #( %tky = tool-%tky %param = tool ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_defaults.
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool FIELDS ( classname maxrows ) WITH CORRESPONDING #( keys ) RESULT DATA(tools).
    MODIFY ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool UPDATE FIELDS ( status classname maxrows )
      WITH VALUE #( FOR tool IN tools
        ( %tky      = tool-%tky
          status    = zif_aib_catalog=>status-draft
          classname = COND #( WHEN tool-classname IS INITIAL THEN zcl_aib_tool_check=>view_handler ELSE tool-classname )
          maxrows   = COND #( WHEN tool-maxrows IS INITIAL THEN 50 ELSE tool-maxrows ) ) ).
  ENDMETHOD.

  METHOD validate_tool.
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(tools)
      ENTITY tool BY \_field ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(fields).
    LOOP AT tools INTO DATA(tool).
      APPEND VALUE #( %tky = tool-%tky %state_area = 'CHECK' ) TO reported-tool.
      TRY.
          check( tool   = VALUE #( tool_name   = tool-toolname
                                   toolset     = tool-toolset
                                   class_name  = tool-classname
                                   source      = to_upper( tool-sourceview )
                                   status      = tool-status
                                   max_rows    = tool-maxrows
                                   description = tool-description )
                 fields = VALUE #( FOR field IN fields
                                   WHERE ( toolname = tool-toolname AND %is_draft = tool-%is_draft )
                                   ( tool_name   = field-toolname
                                     field_name  = field-fieldname
                                     json_name   = field-jsonname
                                     role        = field-fieldrole
                                     filter_kind = field-filterkind ) ) ).
        CATCH zcx_aib_tool INTO DATA(error).
          APPEND VALUE #( %tky = tool-%tky ) TO failed-tool.
          APPEND VALUE #( %tky        = tool-%tky
                          %state_area = 'CHECK'
                          %msg        = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-tool.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD check.
    NEW zcl_aib_tool_check( )->check( tool = tool fields = fields ).
    SELECT SINGLE FROM zaib_toolset FIELDS toolset WHERE toolset = @tool-toolset INTO @DATA(toolset).
    IF sy-subrc <> 0.
      RAISE EXCEPTION NEW zcx_aib_tool( message = |Toolset { tool-toolset } does not exist.| ).
    ENDIF.
    IF zcl_aib_tool_check=>is_callable( tool-status ) = abap_true
        AND tool-class_name = zcl_aib_tool_check=>view_handler
        AND zcl_aib_admin=>is_protected( tool-source ) = abap_false.
      RAISE EXCEPTION NEW zcx_aib_tool(
        message = |{ tool-source } needs an access control and authorizationCheck #MANDATORY.| ).
    ENDIF.
  ENDMETHOD.

  METHOD record_changes.
    DATA(transport) = zcl_aib_transport=>get( ).
    IF transport->is_allowed( 'ZAIB_TOOL' ) = abap_false.
      APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                  text     = zcl_aib_transport=>not_recorded( ) ) TO reported-%other.
      RETURN.
    ENDIF.
    DATA rows TYPE STANDARD TABLE OF zaib_tool WITH EMPTY KEY.
    rows = VALUE #( FOR key IN keys ( tool_name = key-toolname ) ).
    " The tool travels with all its rows: the saved ones, in case they are deleted now, and the new ones
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool BY \_field FIELDS ( fieldname ) WITH CORRESPONDING #( keys ) RESULT DATA(new_fields).
    SELECT FROM zaib_tool_field FIELDS *
      FOR ALL ENTRIES IN @rows WHERE tool_name = @rows-tool_name INTO TABLE @DATA(fields).
    fields = VALUE #( BASE fields FOR child IN new_fields ( tool_name = child-toolname field_name = child-fieldname ) ).
    SORT fields BY tool_name field_name.
    DELETE ADJACENT DUPLICATES FROM fields COMPARING tool_name field_name.
    TRY.
        DATA(request) = transport->record( table = 'ZAIB_TOOL' rows = rows ).
        transport->record( table = 'ZAIB_TOOL_FIELD' rows = fields ).
        APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                    text     = zcl_aib_transport=>recorded( request ) ) TO reported-%other.
      CATCH zcx_aib_tool INTO DATA(error).
        LOOP AT keys INTO DATA(failed_key).
          APPEND VALUE #( %tky = failed_key-%tky ) TO failed-tool.
          APPEND VALUE #( %tky = failed_key-%tky
                          %msg = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-tool.
        ENDLOOP.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS lhc_field DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS set_position FOR DETERMINE ON MODIFY IMPORTING keys FOR field~setposition.
    METHODS touch_tool FOR DETERMINE ON MODIFY IMPORTING keys FOR field~touchtool.
ENDCLASS.
CLASS lhc_field IMPLEMENTATION.
  METHOD set_position.
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY field FIELDS ( fieldposition ) WITH CORRESPONDING #( keys ) RESULT DATA(fields)
      ENTITY field BY \_tool FIELDS ( toolname ) WITH CORRESPONDING #( keys ) RESULT DATA(tools).
    DELETE fields WHERE fieldposition IS NOT INITIAL.
    IF fields IS INITIAL.
      RETURN.
    ENDIF.
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool BY \_field FIELDS ( fieldposition ) WITH CORRESPONDING #( tools ) RESULT DATA(siblings).
    LOOP AT fields INTO DATA(field).
      DATA(position) = 0.
      LOOP AT siblings ASSIGNING FIELD-SYMBOL(<sibling>)
          WHERE toolname = field-toolname AND %is_draft = field-%is_draft.
        position = nmax( val1 = position val2 = <sibling>-fieldposition ).
      ENDLOOP.
      siblings[ %tky = field-%tky ]-fieldposition = position + 10.
      MODIFY ENTITIES OF zr_aib_tooltp IN LOCAL MODE
        ENTITY field UPDATE FIELDS ( fieldposition )
        WITH VALUE #( ( %tky = field-%tky fieldposition = position + 10 ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD touch_tool.
    DATA tool_keys TYPE TABLE FOR READ IMPORT zr_aib_tooltp\\tool.
    LOOP AT keys INTO DATA(key) GROUP BY ( toolname = key-toolname is_draft = key-%is_draft ) INTO DATA(group).
      APPEND VALUE #( toolname = group-toolname %is_draft = group-is_draft ) TO tool_keys.
    ENDLOOP.
    " Empty if the tool itself was deleted
    READ ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool FIELDS ( maxrows ) WITH tool_keys RESULT DATA(tools).
    MODIFY ENTITIES OF zr_aib_tooltp IN LOCAL MODE
      ENTITY tool UPDATE FIELDS ( maxrows ) WITH VALUE #( FOR tool IN tools ( %tky = tool-%tky maxrows = tool-maxrows ) ).
  ENDMETHOD.
ENDCLASS.
