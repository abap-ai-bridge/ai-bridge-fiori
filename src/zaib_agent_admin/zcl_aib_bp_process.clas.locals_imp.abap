CLASS lhc_process DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested FOR process RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested FOR process RESULT result.
    METHODS precheck_create FOR PRECHECK IMPORTING entities FOR CREATE process.
    METHODS validate_process FOR VALIDATE ON SAVE IMPORTING keys FOR process~validateprocess.
    METHODS record_changes FOR VALIDATE ON SAVE IMPORTING keys FOR process~recordchanges.
ENDCLASS.
CLASS lhc_process IMPLEMENTATION.
  METHOD get_global_authorizations.
    DATA(allowed) = COND #( WHEN zcl_aib_agent_admin=>may_maintain_process( ) = abap_true
                             AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_PROCESS' ) = abap_true
                            THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    result = VALUE #( %create = allowed %update = allowed %delete = allowed %action-edit = allowed ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    LOOP AT keys INTO DATA(row).
      DATA(allowed) = COND #( WHEN zcl_aib_agent_admin=>may_maintain_process( row-processid ) = abap_true
                               AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_PROCESS' ) = abap_true
                              THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky = row-%tky %update = allowed %delete = allowed %action-edit = allowed ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_create.
    LOOP AT entities INTO DATA(entity) WHERE processid IS NOT INITIAL.
      IF zcl_aib_agent_admin=>may_maintain_process( entity-processid ) = abap_false.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-process.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %element-processid = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_agent_admin=>not_allowed( entity-processid ) ) )
          TO reported-process.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_process.
    READ ENTITIES OF zr_aib_processtp IN LOCAL MODE
      ENTITY process ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(rows).
    LOOP AT rows INTO DATA(row).
      APPEND VALUE #( %tky = row-%tky %state_area = 'CHECK' ) TO reported-process.
      DATA(message) = zcl_aib_agent_admin=>check_process( VALUE #(
        access_id             = row-processid
        model_alias           = row-modelalias
        max_steps             = row-maxsteps
        max_tokens            = row-maxtokens ) ).
      IF message IS NOT INITIAL.
        APPEND VALUE #( %tky = row-%tky ) TO failed-process.
        APPEND VALUE #( %tky        = row-%tky
                        %state_area = 'CHECK'
                        %msg        = NEW zcx_aib_message( text = message ) ) TO reported-process.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD record_changes.
    DATA(transport) = zcl_aib_transport=>get( ).
    IF transport->is_allowed( 'ZAIB_PROCESS' ) = abap_false.
      APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                  text     = zcl_aib_transport=>not_recorded( ) ) TO reported-%other.
      RETURN.
    ENDIF.
    DATA rows TYPE STANDARD TABLE OF zaib_process WITH EMPTY KEY.
    rows = VALUE #( FOR key IN keys ( access_id = key-processid ) ).
    TRY.
        DATA(request) = transport->record( table = 'ZAIB_PROCESS' rows = rows ).
        APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                    text     = zcl_aib_transport=>recorded( request ) ) TO reported-%other.
      CATCH zcx_aib_tool INTO DATA(error).
        LOOP AT keys INTO DATA(failed_key).
          APPEND VALUE #( %tky = failed_key-%tky ) TO failed-process.
          APPEND VALUE #( %tky = failed_key-%tky
                          %msg = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-process.
        ENDLOOP.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
