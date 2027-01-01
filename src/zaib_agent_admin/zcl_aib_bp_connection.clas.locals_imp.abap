CLASS lhc_connection DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    TYPES tt_key TYPE TABLE FOR READ IMPORT zr_aib_connectiontp\\connection.
    TYPES tt_connection TYPE TABLE FOR READ RESULT zr_aib_connectiontp\\connection.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested FOR connection RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested FOR connection RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested FOR connection RESULT result.
    METHODS precheck_create FOR PRECHECK IMPORTING entities FOR CREATE connection.
    METHODS release FOR MODIFY IMPORTING keys FOR ACTION connection~release RESULT result.
    METHODS withdraw FOR MODIFY IMPORTING keys FOR ACTION connection~withdraw RESULT result.
    METHODS back_to_draft FOR MODIFY IMPORTING keys FOR ACTION connection~backtodraft RESULT result.
    METHODS set_defaults FOR DETERMINE ON MODIFY IMPORTING keys FOR connection~setdefaults.
    METHODS validate_connection FOR VALIDATE ON SAVE IMPORTING keys FOR connection~validateconnection.
    METHODS set_status
      IMPORTING keys          TYPE tt_key
                status        TYPE zaib_llm_conn-status
      RETURNING VALUE(result) TYPE tt_connection.
ENDCLASS.
CLASS lhc_connection IMPLEMENTATION.
  METHOD get_global_authorizations.
    DATA(allowed) = COND #( WHEN zcl_aib_agent_admin=>may_maintain_connection( ) = abap_true
                            THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    result = VALUE #( %create = allowed %update = allowed %delete = allowed %action-edit = allowed ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    LOOP AT keys INTO DATA(row).
      DATA(allowed) = COND #( WHEN zcl_aib_agent_admin=>may_maintain_connection( row-connectionid ) = abap_true
                              THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky = row-%tky %update = allowed %delete = allowed %action-edit = allowed ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_aib_connectiontp IN LOCAL MODE
      ENTITY connection FIELDS ( status ) WITH CORRESPONDING #( keys ) RESULT DATA(connections).
    LOOP AT connections INTO DATA(connection).
      SELECT SINGLE FROM zaib_llm_model FIELDS @abap_true WHERE conn_id = @connection-connectionid INTO @DATA(has_models).
      IF sy-subrc <> 0.
        has_models = abap_false.
      ENDIF.
      APPEND VALUE #(
        LET s = connection-status status = zif_aib_catalog=>status
            on = if_abap_behv=>fc-o-enabled off = if_abap_behv=>fc-o-disabled IN
        %tky                = connection-%tky
        %delete             = COND #( WHEN s = status-draft AND has_models = abap_false THEN on ELSE off )
        %action-release     = COND #( WHEN s = status-released THEN off ELSE on )
        %action-withdraw    = COND #( WHEN s = status-released THEN on ELSE off )
        %action-backtodraft = COND #( WHEN s = status-draft THEN off ELSE on ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_create.
    LOOP AT entities INTO DATA(entity) WHERE connectionid IS NOT INITIAL.
      IF zcl_aib_agent_admin=>may_maintain_connection( entity-connectionid ) = abap_false.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-connection.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %element-connectionid = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_agent_admin=>not_allowed( entity-connectionid ) ) )
          TO reported-connection.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD release.
    result = VALUE #( FOR row IN set_status( keys = CORRESPONDING #( keys ) status = zif_aib_catalog=>status-released )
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
    MODIFY ENTITIES OF zr_aib_connectiontp IN LOCAL MODE
      ENTITY connection UPDATE FIELDS ( status ) WITH VALUE #( FOR key IN keys ( %tky = key-%tky status = status ) ).
    READ ENTITIES OF zr_aib_connectiontp IN LOCAL MODE
      ENTITY connection ALL FIELDS WITH CORRESPONDING #( keys ) RESULT result.
  ENDMETHOD.

  METHOD set_defaults.
    MODIFY ENTITIES OF zr_aib_connectiontp IN LOCAL MODE
      ENTITY connection UPDATE FIELDS ( status )
      WITH VALUE #( FOR key IN keys ( %tky = key-%tky status = zif_aib_catalog=>status-draft ) ).
  ENDMETHOD.

  METHOD validate_connection.
    READ ENTITIES OF zr_aib_connectiontp IN LOCAL MODE
      ENTITY connection ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(rows).
    LOOP AT rows INTO DATA(row).
      APPEND VALUE #( %tky = row-%tky %state_area = 'CHECK' ) TO reported-connection.
      DATA(message) = zcl_aib_agent_admin=>check_connection( VALUE #(
        conn_id               = row-connectionid
        status                = row-status
        api_format            = row-apiformat
        dest_name             = row-destination
        url_path              = row-urlpath
        auth_mode             = row-authmode
        timeout_sec           = row-timeoutseconds
        description           = row-description ) ).
      IF message IS NOT INITIAL.
        APPEND VALUE #( %tky = row-%tky ) TO failed-connection.
        APPEND VALUE #( %tky        = row-%tky
                        %state_area = 'CHECK'
                        %msg        = NEW zcx_aib_message( text = message ) ) TO reported-connection.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
