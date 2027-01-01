CLASS lhc_access DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    TYPES tt_key TYPE TABLE FOR READ IMPORT zr_aib_accesstp\\access.
    TYPES tt_access TYPE TABLE FOR READ RESULT zr_aib_accesstp\\access.
    TYPES tt_toolset TYPE STANDARD TABLE OF zaib_acc_toolset-toolset WITH EMPTY KEY.
    TYPES tt_tool TYPE STANDARD TABLE OF zaib_acc_tool-tool_name WITH EMPTY KEY.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested FOR access RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested FOR access RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested FOR access RESULT result.
    METHODS precheck_create FOR PRECHECK IMPORTING entities FOR CREATE access.
    METHODS precheck_add_toolset FOR PRECHECK IMPORTING entities FOR CREATE access\_toolset.
    METHODS precheck_add_tool FOR PRECHECK IMPORTING entities FOR CREATE access\_tool.
    METHODS release FOR MODIFY IMPORTING keys FOR ACTION access~release RESULT result.
    METHODS deprecate FOR MODIFY IMPORTING keys FOR ACTION access~deprecate RESULT result.
    METHODS withdraw FOR MODIFY IMPORTING keys FOR ACTION access~withdraw RESULT result.
    METHODS back_to_draft FOR MODIFY IMPORTING keys FOR ACTION access~backtodraft RESULT result.
    METHODS set_defaults FOR DETERMINE ON MODIFY IMPORTING keys FOR access~setdefaults.
    METHODS validate_access FOR VALIDATE ON SAVE IMPORTING keys FOR access~validateaccess.
    METHODS record_changes FOR VALIDATE ON SAVE IMPORTING keys FOR access~recordchanges.
    METHODS set_status
      IMPORTING keys          TYPE tt_key
                status        TYPE zaib_access-status
      RETURNING VALUE(result) TYPE tt_access.
    METHODS check
      IMPORTING access   TYPE zaib_access
                toolsets TYPE tt_toolset
                tools    TYPE tt_tool
      RAISING   zcx_aib_tool.
ENDCLASS.
CLASS lhc_access IMPLEMENTATION.
  METHOD get_global_authorizations.
    DATA(allowed) = COND #( WHEN zcl_aib_admin=>may_maintain_access( ) = abap_true
                             AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_ACCESS' ) = abap_true
                            THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    result = VALUE #( %create = allowed %update = allowed %delete = allowed %action-edit = allowed ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    LOOP AT keys INTO DATA(key).
      DATA(allowed) = COND #( WHEN zcl_aib_admin=>may_maintain_access( key-accessid ) = abap_true
                               AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_ACCESS' ) = abap_true
                              THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky = key-%tky %update = allowed %delete = allowed %action-edit = allowed ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access FIELDS ( status ) WITH CORRESPONDING #( keys ) RESULT DATA(accesses).
    LOOP AT accesses INTO DATA(access).
      SELECT SINGLE FROM zaib_access FIELDS @abap_true WHERE access_id = @access-accessid INTO @DATA(is_saved).
      IF sy-subrc <> 0.
        is_saved = abap_false.
      ENDIF.
      APPEND VALUE #(
        LET s = access-status status = zif_aib_catalog=>status
            on = if_abap_behv=>fc-o-enabled off = if_abap_behv=>fc-o-disabled IN
        %tky                = access-%tky
        %field-kind         = COND #( WHEN is_saved = abap_true THEN if_abap_behv=>fc-f-read_only
                                      ELSE if_abap_behv=>fc-f-unrestricted )
        " The name of a released access point stays taken: it is part of the address clients use
        %delete             = COND #( WHEN s = status-draft THEN on ELSE off )
        %action-release     = COND #( WHEN s = status-released THEN off ELSE on )
        %action-deprecate   = COND #( WHEN s = status-released THEN on ELSE off )
        %action-withdraw    = COND #( WHEN s = status-released OR s = status-deprecated THEN on ELSE off )
        %action-backtodraft = COND #( WHEN s = status-draft THEN off ELSE on ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_create.
    LOOP AT entities INTO DATA(entity) WHERE accessid IS NOT INITIAL.
      IF zcl_aib_admin=>may_maintain_access( entity-accessid ) = abap_false.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-access.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %element-accessid = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_admin=>access_not_allowed( entity-accessid ) ) )
          TO reported-access.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_add_toolset.
    " Whoever maintains an access point must not open toolsets of other people with it
    LOOP AT entities INTO DATA(entity).
      LOOP AT entity-%target INTO DATA(row) WHERE toolset IS NOT INITIAL.
        IF zcl_aib_admin=>may_maintain( row-toolset ) = abap_false.
          APPEND VALUE #( %cid = row-%cid %key = row-%key %is_draft = row-%is_draft
                          %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-assignedtoolset.
          APPEND VALUE #( %cid = row-%cid %key = row-%key %is_draft = row-%is_draft
                          %element-toolset = if_abap_behv=>mk-on
                          %msg = NEW zcx_aib_message( text = zcl_aib_admin=>not_allowed( row-toolset ) ) )
            TO reported-assignedtoolset.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_add_tool.
    LOOP AT entities INTO DATA(entity).
      LOOP AT entity-%target INTO DATA(row) WHERE toolname IS NOT INITIAL.
        DATA(message) = zcl_aib_admin=>why_not_tool( row-toolname ).
        IF message IS NOT INITIAL.
          APPEND VALUE #( %cid = row-%cid %key = row-%key %is_draft = row-%is_draft
                          %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-assignedtool.
          APPEND VALUE #( %cid = row-%cid %key = row-%key %is_draft = row-%is_draft
                          %element-toolname = if_abap_behv=>mk-on
                          %msg = NEW zcx_aib_message( text = message ) ) TO reported-assignedtool.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD release.
    result = VALUE #( FOR row IN set_status( keys = CORRESPONDING #( keys ) status = zif_aib_catalog=>status-released )
                      ( %tky = row-%tky %param = row ) ).
  ENDMETHOD.

  METHOD deprecate.
    result = VALUE #( FOR row IN set_status( keys = CORRESPONDING #( keys ) status = zif_aib_catalog=>status-deprecated )
                      ( %tky = row-%tky %param = row ) ).
  ENDMETHOD.

  METHOD withdraw.
    result = VALUE #( FOR row IN set_status( keys = CORRESPONDING #( keys ) status = zif_aib_catalog=>status-removed )
                      ( %tky = row-%tky %param = row ) ).
  ENDMETHOD.

  METHOD back_to_draft.
    result = VALUE #( FOR row IN set_status( keys = CORRESPONDING #( keys ) status = zif_aib_catalog=>status-draft )
                      ( %tky = row-%tky %param = row ) ).
  ENDMETHOD.

  METHOD set_status.
    MODIFY ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access UPDATE FIELDS ( status ) WITH VALUE #( FOR key IN keys ( %tky = key-%tky status = status ) ).
    READ ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access ALL FIELDS WITH CORRESPONDING #( keys ) RESULT result.
  ENDMETHOD.

  METHOD set_defaults.
    READ ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access FIELDS ( language callspermin ) WITH CORRESPONDING #( keys ) RESULT DATA(accesses).
    MODIFY ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access UPDATE FIELDS ( status language callspermin )
      WITH VALUE #( FOR access IN accesses
        ( %tky        = access-%tky
          status      = zif_aib_catalog=>status-draft
          language    = COND #( WHEN access-language IS INITIAL THEN 'E' ELSE access-language )
          callspermin = COND #( WHEN access-callspermin IS INITIAL THEN zcl_aib_limiter=>default_calls
                                ELSE access-callspermin ) ) ).
  ENDMETHOD.

  METHOD validate_access.
    READ ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(accesses)
      ENTITY access BY \_toolset ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(toolsets)
      ENTITY access BY \_tool ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(tools).
    LOOP AT accesses INTO DATA(access).
      APPEND VALUE #( %tky = access-%tky %state_area = 'CHECK' ) TO reported-access.
      TRY.
          check( access   = VALUE #( access_id     = access-accessid
                                     kind          = access-kind
                                     description   = access-description
                                     calls_per_min = access-callspermin
                                     may_write     = access-maywrite
                                     log_sap       = access-logsap
                                     log_edge      = access-logedge )
                 toolsets = VALUE #( FOR toolset IN toolsets
                                     WHERE ( accessid = access-accessid AND %is_draft = access-%is_draft )
                                     ( toolset-toolset ) )
                 tools    = VALUE #( FOR tool IN tools
                                     WHERE ( accessid = access-accessid AND %is_draft = access-%is_draft )
                                     ( tool-toolname ) ) ).
        CATCH zcx_aib_tool INTO DATA(error).
          APPEND VALUE #( %tky = access-%tky ) TO failed-access.
          APPEND VALUE #( %tky        = access-%tky
                          %state_area = 'CHECK'
                          %msg        = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-access.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD check.
    NEW zcl_aib_tool_check( )->check_id( access-access_id ).
    IF access-description IS INITIAL.
      RAISE EXCEPTION NEW zcx_aib_tool( message = `Description is mandatory.` ).
    ENDIF.
    IF access-calls_per_min < 0.
      RAISE EXCEPTION NEW zcx_aib_tool( message = `Calls per minute must not be negative.` ).
    ENDIF.
    zcl_aib_audit=>check_levels( log_sap = access-log_sap log_edge = access-log_edge ).
    CASE access-kind.
      WHEN zif_aib_catalog=>kind-server.
        IF tools IS NOT INITIAL.
          RAISE EXCEPTION NEW zcx_aib_tool( message = `A server gets its tools through toolsets, not one by one.` ).
        ENDIF.
      WHEN zif_aib_catalog=>kind-process.
        IF toolsets IS NOT INITIAL.
          RAISE EXCEPTION NEW zcx_aib_tool( message = `A process gets single tools, not toolsets.` ).
        ENDIF.
        IF access-may_write = abap_true.
          RAISE EXCEPTION NEW zcx_aib_tool( message = `A process only reads, it cannot offer writing tools.` ).
        ENDIF.
      WHEN OTHERS.
        RAISE EXCEPTION NEW zcx_aib_tool( message = |Kind { access-kind } does not exist.| ).
    ENDCASE.
    LOOP AT toolsets INTO DATA(toolset).
      SELECT SINGLE FROM zaib_toolset FIELDS toolset WHERE toolset = @toolset INTO @DATA(found_toolset).
      IF sy-subrc <> 0.
        RAISE EXCEPTION NEW zcx_aib_tool( message = |Toolset { toolset } does not exist.| ).
      ENDIF.
    ENDLOOP.
    LOOP AT tools INTO DATA(tool).
      SELECT SINGLE FROM zaib_tool FIELDS tool_name WHERE tool_name = @tool INTO @DATA(found_tool).
      IF sy-subrc <> 0.
        RAISE EXCEPTION NEW zcx_aib_tool( message = |Tool { tool } does not exist.| ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD record_changes.
    DATA(transport) = zcl_aib_transport=>get( ).
    IF transport->is_allowed( 'ZAIB_ACCESS' ) = abap_false.
      APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                  text     = zcl_aib_transport=>not_recorded( ) ) TO reported-%other.
      RETURN.
    ENDIF.
    DATA rows TYPE STANDARD TABLE OF zaib_access WITH EMPTY KEY.
    rows = VALUE #( FOR key IN keys ( access_id = key-accessid ) ).
    " The access point travels with all its rows: the saved ones, in case they are deleted now, and the new ones
    READ ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access BY \_toolset FIELDS ( toolset ) WITH CORRESPONDING #( keys ) RESULT DATA(new_toolsets)
      ENTITY access BY \_tool FIELDS ( toolname ) WITH CORRESPONDING #( keys ) RESULT DATA(new_tools).
    SELECT FROM zaib_acc_toolset FIELDS *
      FOR ALL ENTRIES IN @rows WHERE access_id = @rows-access_id INTO TABLE @DATA(toolsets).
    toolsets = VALUE #( BASE toolsets FOR new_toolset IN new_toolsets
                        ( access_id = new_toolset-accessid toolset = new_toolset-toolset ) ).
    SORT toolsets BY access_id toolset.
    DELETE ADJACENT DUPLICATES FROM toolsets COMPARING access_id toolset.
    SELECT FROM zaib_acc_tool FIELDS *
      FOR ALL ENTRIES IN @rows WHERE access_id = @rows-access_id INTO TABLE @DATA(tools).
    tools = VALUE #( BASE tools FOR new_tool IN new_tools
                     ( access_id = new_tool-accessid tool_name = new_tool-toolname ) ).
    SORT tools BY access_id tool_name.
    DELETE ADJACENT DUPLICATES FROM tools COMPARING access_id tool_name.
    TRY.
        DATA(request) = transport->record( table = 'ZAIB_ACCESS' rows = rows ).
        transport->record( table = 'ZAIB_ACC_TOOLSET' rows = toolsets ).
        transport->record( table = 'ZAIB_ACC_TOOL' rows = tools ).
        APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                    text     = zcl_aib_transport=>recorded( request ) ) TO reported-%other.
      CATCH zcx_aib_tool INTO DATA(error).
        LOOP AT keys INTO DATA(failed_key).
          APPEND VALUE #( %tky = failed_key-%tky ) TO failed-access.
          APPEND VALUE #( %tky = failed_key-%tky
                          %msg = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-access.
        ENDLOOP.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.

CLASS lhc_assigned_toolset DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS touch_access FOR DETERMINE ON MODIFY IMPORTING keys FOR assignedtoolset~touchaccess.
ENDCLASS.
CLASS lhc_assigned_toolset IMPLEMENTATION.
  METHOD touch_access.
    DATA access_keys TYPE TABLE FOR READ IMPORT zr_aib_accesstp\\access.
    LOOP AT keys INTO DATA(key) GROUP BY ( accessid = key-accessid is_draft = key-%is_draft ) INTO DATA(group).
      APPEND VALUE #( accessid = group-accessid %is_draft = group-is_draft ) TO access_keys.
    ENDLOOP.
    " Empty if the access point itself was deleted
    READ ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access FIELDS ( callspermin ) WITH access_keys RESULT DATA(accesses).
    MODIFY ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access UPDATE FIELDS ( callspermin )
      WITH VALUE #( FOR access IN accesses ( %tky = access-%tky callspermin = access-callspermin ) ).
  ENDMETHOD.
ENDCLASS.

CLASS lhc_assigned_tool DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS precheck_update FOR PRECHECK IMPORTING entities FOR UPDATE assignedtool.
    METHODS touch_access FOR DETERMINE ON MODIFY IMPORTING keys FOR assignedtool~touchaccess.
ENDCLASS.
CLASS lhc_assigned_tool IMPLEMENTATION.
  METHOD precheck_update.
    " Switching a tool on opens it, switching it off is always allowed
    LOOP AT entities INTO DATA(entity) WHERE %control-isenabled = if_abap_behv=>mk-on AND isenabled = abap_true.
      DATA(message) = zcl_aib_admin=>why_not_tool( entity-toolname ).
      IF message IS NOT INITIAL.
        APPEND VALUE #( %tky = entity-%tky %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-assignedtool.
        APPEND VALUE #( %tky = entity-%tky %element-isenabled = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = message ) ) TO reported-assignedtool.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD touch_access.
    DATA access_keys TYPE TABLE FOR READ IMPORT zr_aib_accesstp\\access.
    LOOP AT keys INTO DATA(key) GROUP BY ( accessid = key-accessid is_draft = key-%is_draft ) INTO DATA(group).
      APPEND VALUE #( accessid = group-accessid %is_draft = group-is_draft ) TO access_keys.
    ENDLOOP.
    " Empty if the access point itself was deleted
    READ ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access FIELDS ( callspermin ) WITH access_keys RESULT DATA(accesses).
    MODIFY ENTITIES OF zr_aib_accesstp IN LOCAL MODE
      ENTITY access UPDATE FIELDS ( callspermin )
      WITH VALUE #( FOR access IN accesses ( %tky = access-%tky callspermin = access-callspermin ) ).
  ENDMETHOD.
ENDCLASS.
