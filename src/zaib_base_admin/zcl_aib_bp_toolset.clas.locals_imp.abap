CLASS lhc_toolset DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    TYPES tt_key TYPE TABLE FOR READ IMPORT zr_aib_toolsettp\\toolset.
    TYPES tt_toolset TYPE TABLE FOR READ RESULT zr_aib_toolsettp\\toolset.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested FOR toolset RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested FOR toolset RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested FOR toolset RESULT result.
    METHODS precheck_create FOR PRECHECK IMPORTING entities FOR CREATE toolset.
    METHODS release FOR MODIFY IMPORTING keys FOR ACTION toolset~release RESULT result.
    METHODS deprecate FOR MODIFY IMPORTING keys FOR ACTION toolset~deprecate RESULT result.
    METHODS withdraw FOR MODIFY IMPORTING keys FOR ACTION toolset~withdraw RESULT result.
    METHODS back_to_draft FOR MODIFY IMPORTING keys FOR ACTION toolset~backtodraft RESULT result.
    METHODS set_defaults FOR DETERMINE ON MODIFY IMPORTING keys FOR toolset~setdefaults.
    METHODS validate_toolset FOR VALIDATE ON SAVE IMPORTING keys FOR toolset~validatetoolset.
    METHODS record_changes FOR VALIDATE ON SAVE IMPORTING keys FOR toolset~recordchanges.
    METHODS set_status
      IMPORTING keys          TYPE tt_key
                status        TYPE zaib_toolset-status
      RETURNING VALUE(result) TYPE tt_toolset.
ENDCLASS.
CLASS lhc_toolset IMPLEMENTATION.
  METHOD get_global_authorizations.
    DATA(allowed) = COND #( WHEN zcl_aib_admin=>may_maintain( ) = abap_true
                             AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_TOOLSET' ) = abap_true
                            THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    result = VALUE #( %create = allowed %update = allowed %delete = allowed %action-edit = allowed ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    LOOP AT keys INTO DATA(key).
      DATA(allowed) = COND #( WHEN zcl_aib_admin=>may_maintain( key-toolset ) = abap_true
                               AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_TOOLSET' ) = abap_true
                              THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky = key-%tky %update = allowed %delete = allowed %action-edit = allowed ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_aib_toolsettp IN LOCAL MODE
      ENTITY toolset FIELDS ( status ) WITH CORRESPONDING #( keys ) RESULT DATA(toolsets).
    LOOP AT toolsets INTO DATA(toolset).
      SELECT SINGLE FROM zaib_tool FIELDS @abap_true WHERE toolset = @toolset-toolset INTO @DATA(has_tools).
      IF sy-subrc <> 0.
        has_tools = abap_false.
      ENDIF.
      " The assignment would stay and open a new toolset of the same name at once
      SELECT SINGLE FROM zaib_acc_toolset FIELDS @abap_true WHERE toolset = @toolset-toolset INTO @DATA(is_assigned).
      IF sy-subrc <> 0.
        is_assigned = abap_false.
      ENDIF.
      SELECT SINGLE FROM zaib_skill FIELDS @abap_true WHERE toolset = @toolset-toolset INTO @DATA(has_skills).
      IF sy-subrc <> 0.
        has_skills = abap_false.
      ENDIF.
      APPEND VALUE #(
        LET s = toolset-status status = zif_aib_catalog=>status
            on = if_abap_behv=>fc-o-enabled off = if_abap_behv=>fc-o-disabled IN
        %tky                = toolset-%tky
        %delete             = COND #( WHEN s = status-draft AND has_tools = abap_false
                                          AND has_skills = abap_false AND is_assigned = abap_false THEN on ELSE off )
        %action-release     = COND #( WHEN s = status-released THEN off ELSE on )
        %action-deprecate   = COND #( WHEN s = status-released THEN on ELSE off )
        %action-withdraw    = COND #( WHEN s = status-released OR s = status-deprecated THEN on ELSE off )
        %action-backtodraft = COND #( WHEN s = status-draft THEN off ELSE on ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_create.
    LOOP AT entities INTO DATA(entity) WHERE toolset IS NOT INITIAL.
      IF zcl_aib_admin=>may_maintain( entity-toolset ) = abap_false.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-toolset.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %element-toolset = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_admin=>not_allowed( entity-toolset ) ) )
          TO reported-toolset.
      ENDIF.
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
    MODIFY ENTITIES OF zr_aib_toolsettp IN LOCAL MODE
      ENTITY toolset UPDATE FIELDS ( status ) WITH VALUE #( FOR key IN keys ( %tky = key-%tky status = status ) ).
    READ ENTITIES OF zr_aib_toolsettp IN LOCAL MODE
      ENTITY toolset ALL FIELDS WITH CORRESPONDING #( keys ) RESULT result.
  ENDMETHOD.

  METHOD set_defaults.
    MODIFY ENTITIES OF zr_aib_toolsettp IN LOCAL MODE
      ENTITY toolset UPDATE FIELDS ( status )
      WITH VALUE #( FOR key IN keys ( %tky = key-%tky status = zif_aib_catalog=>status-draft ) ).
  ENDMETHOD.

  METHOD validate_toolset.
    READ ENTITIES OF zr_aib_toolsettp IN LOCAL MODE
      ENTITY toolset ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(toolsets).
    LOOP AT toolsets INTO DATA(toolset).
      APPEND VALUE #( %tky = toolset-%tky %state_area = 'CHECK' ) TO reported-toolset.
      TRY.
          NEW zcl_aib_tool_check( )->check_id( toolset-toolset ).
          IF toolset-description IS INITIAL.
            RAISE EXCEPTION NEW zcx_aib_tool( message = `Description is mandatory.` ).
          ENDIF.
          zcl_aib_audit=>check_levels( log_sap = toolset-logsap log_edge = toolset-logedge ).
          " Otherwise the switch would make tools disappear without a word
          NEW zcl_aib_tool_check( )->check_toolset( VALUE #( toolset      = toolset-toolset
                                                             is_protected = toolset-isprotected ) ).
        CATCH zcx_aib_tool INTO DATA(error).
          APPEND VALUE #( %tky = toolset-%tky ) TO failed-toolset.
          APPEND VALUE #( %tky        = toolset-%tky
                          %state_area = 'CHECK'
                          %msg        = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-toolset.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD record_changes.
    DATA(transport) = zcl_aib_transport=>get( ).
    IF transport->is_allowed( 'ZAIB_TOOLSET' ) = abap_false.
      APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                  text     = zcl_aib_transport=>not_recorded( ) ) TO reported-%other.
      RETURN.
    ENDIF.
    DATA rows TYPE STANDARD TABLE OF zaib_toolset WITH EMPTY KEY.
    rows = VALUE #( FOR key IN keys ( toolset = key-toolset ) ).
    TRY.
        DATA(request) = transport->record( table = 'ZAIB_TOOLSET' rows = rows ).
        APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                    text     = zcl_aib_transport=>recorded( request ) ) TO reported-%other.
      CATCH zcx_aib_tool INTO DATA(error).
        LOOP AT keys INTO DATA(failed_key).
          APPEND VALUE #( %tky = failed_key-%tky ) TO failed-toolset.
          APPEND VALUE #( %tky = failed_key-%tky
                          %msg = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-toolset.
        ENDLOOP.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
