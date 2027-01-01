CLASS lhc_model DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested FOR model RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested FOR model RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested FOR model RESULT result.
    METHODS precheck_create FOR PRECHECK IMPORTING entities FOR CREATE model.
    METHODS precheck_update FOR PRECHECK IMPORTING entities FOR UPDATE model.
    METHODS validate_model FOR VALIDATE ON SAVE IMPORTING keys FOR model~validatemodel.
ENDCLASS.
CLASS lhc_model IMPLEMENTATION.
  METHOD get_global_authorizations.
    DATA(allowed) = COND #( WHEN zcl_aib_agent_admin=>may_maintain_connection( ) = abap_true
                            THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    result = VALUE #( %create = allowed %update = allowed %delete = allowed %action-edit = allowed ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_aib_modeltp IN LOCAL MODE
      ENTITY model FIELDS ( connectionid ) WITH CORRESPONDING #( keys ) RESULT DATA(models).
    LOOP AT models INTO DATA(row).
      DATA(allowed) = COND #( WHEN zcl_aib_agent_admin=>may_maintain_connection( row-connectionid ) = abap_true
                              THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky = row-%tky %update = allowed %delete = allowed %action-edit = allowed ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    LOOP AT keys INTO DATA(key).
      SELECT SINGLE FROM zaib_process FIELDS @abap_true WHERE model_alias = @key-modelalias INTO @DATA(is_used).
      IF sy-subrc <> 0.
        is_used = abap_false.
      ENDIF.
      APPEND VALUE #( %tky    = key-%tky
                      %delete = COND #( WHEN is_used = abap_true THEN if_abap_behv=>fc-o-disabled
                                        ELSE if_abap_behv=>fc-o-enabled ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_create.
    LOOP AT entities INTO DATA(entity) WHERE connectionid IS NOT INITIAL.
      IF zcl_aib_agent_admin=>may_maintain_connection( entity-connectionid ) = abap_false.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-model.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %element-connectionid = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_agent_admin=>not_allowed( entity-connectionid ) ) )
          TO reported-model.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_update.
    " Another connection means that the data of the processes goes somewhere else
    LOOP AT entities INTO DATA(entity) WHERE %control-connectionid = if_abap_behv=>mk-on AND connectionid IS NOT INITIAL.
      IF zcl_aib_agent_admin=>may_maintain_connection( entity-connectionid ) = abap_false.
        APPEND VALUE #( %tky = entity-%tky %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-model.
        APPEND VALUE #( %tky = entity-%tky %element-connectionid = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_agent_admin=>not_allowed( entity-connectionid ) ) )
          TO reported-model.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_model.
    READ ENTITIES OF zr_aib_modeltp IN LOCAL MODE
      ENTITY model ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(rows).
    LOOP AT rows INTO DATA(row).
      APPEND VALUE #( %tky = row-%tky %state_area = 'CHECK' ) TO reported-model.
      DATA(message) = zcl_aib_agent_admin=>check_model( VALUE #(
        model_alias           = row-modelalias
        conn_id               = row-connectionid
        model_id              = row-modelid
        max_output            = row-maxoutput
        effort                = row-effort
        description           = row-description ) ).
      IF message IS NOT INITIAL.
        APPEND VALUE #( %tky = row-%tky ) TO failed-model.
        APPEND VALUE #( %tky        = row-%tky
                        %state_area = 'CHECK'
                        %msg        = NEW zcx_aib_message( text = message ) ) TO reported-model.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
