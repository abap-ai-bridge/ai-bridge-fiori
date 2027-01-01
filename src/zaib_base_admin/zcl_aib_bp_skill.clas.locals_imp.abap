CLASS lhc_skill DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    TYPES tt_key TYPE TABLE FOR READ IMPORT zr_aib_skilltp\\skill.
    TYPES tt_skill TYPE TABLE FOR READ RESULT zr_aib_skilltp\\skill.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested FOR skill RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested FOR skill RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested FOR skill RESULT result.
    METHODS precheck_create FOR PRECHECK IMPORTING entities FOR CREATE skill.
    METHODS precheck_update FOR PRECHECK IMPORTING entities FOR UPDATE skill.
    METHODS release FOR MODIFY IMPORTING keys FOR ACTION skill~release RESULT result.
    METHODS deprecate FOR MODIFY IMPORTING keys FOR ACTION skill~deprecate RESULT result.
    METHODS withdraw FOR MODIFY IMPORTING keys FOR ACTION skill~withdraw RESULT result.
    METHODS back_to_draft FOR MODIFY IMPORTING keys FOR ACTION skill~backtodraft RESULT result.
    METHODS set_defaults FOR DETERMINE ON MODIFY IMPORTING keys FOR skill~setdefaults.
    METHODS validate_skill FOR VALIDATE ON SAVE IMPORTING keys FOR skill~validateskill.
    METHODS record_changes FOR VALIDATE ON SAVE IMPORTING keys FOR skill~recordchanges.
    METHODS set_status
      IMPORTING keys          TYPE tt_key
                status        TYPE zaib_skill-status
      RETURNING VALUE(result) TYPE tt_skill.
ENDCLASS.
CLASS lhc_skill IMPLEMENTATION.
  METHOD get_global_authorizations.
    DATA(allowed) = COND #( WHEN zcl_aib_admin=>may_maintain( ) = abap_true
                             AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_SKILL' ) = abap_true
                            THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
    result = VALUE #( %create = allowed %update = allowed %delete = allowed %action-edit = allowed ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    READ ENTITIES OF zr_aib_skilltp IN LOCAL MODE
      ENTITY skill FIELDS ( toolset ) WITH CORRESPONDING #( keys ) RESULT DATA(skills).
    LOOP AT skills INTO DATA(skill).
      DATA(allowed) = COND #( WHEN zcl_aib_admin=>may_maintain( skill-toolset ) = abap_true
                               AND zcl_aib_transport=>get( )->is_editable( 'ZAIB_SKILL' ) = abap_true
                              THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ).
      APPEND VALUE #( %tky = skill-%tky %update = allowed %delete = allowed %action-edit = allowed ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_aib_skilltp IN LOCAL MODE
      ENTITY skill FIELDS ( status ) WITH CORRESPONDING #( keys ) RESULT DATA(skills).
    result = VALUE #( LET status = zif_aib_catalog=>status
                          on = if_abap_behv=>fc-o-enabled off = if_abap_behv=>fc-o-disabled IN
      FOR skill IN skills LET s = skill-status IN (
        %tky                = skill-%tky
        %delete             = COND #( WHEN s = status-draft THEN on ELSE off )
        %action-release     = COND #( WHEN s = status-released THEN off ELSE on )
        %action-deprecate   = COND #( WHEN s = status-released THEN on ELSE off )
        %action-withdraw    = COND #( WHEN s = status-released OR s = status-deprecated THEN on ELSE off )
        %action-backtodraft = COND #( WHEN s = status-draft THEN off ELSE on ) ) ).
  ENDMETHOD.

  METHOD precheck_create.
    LOOP AT entities INTO DATA(entity) WHERE toolset IS NOT INITIAL.
      IF zcl_aib_admin=>may_maintain( entity-toolset ) = abap_false.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-skill.
        APPEND VALUE #( %cid = entity-%cid %key = entity-%key %is_draft = entity-%is_draft
                        %element-toolset = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_admin=>not_allowed( entity-toolset ) ) )
          TO reported-skill.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD precheck_update.
    LOOP AT entities INTO DATA(entity) WHERE %control-toolset = if_abap_behv=>mk-on AND toolset IS NOT INITIAL.
      IF zcl_aib_admin=>may_maintain( entity-toolset ) = abap_false.
        APPEND VALUE #( %tky = entity-%tky %fail-cause = if_abap_behv=>cause-unauthorized ) TO failed-skill.
        APPEND VALUE #( %tky = entity-%tky %element-toolset = if_abap_behv=>mk-on
                        %msg = NEW zcx_aib_message( text = zcl_aib_admin=>not_allowed( entity-toolset ) ) )
          TO reported-skill.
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
    MODIFY ENTITIES OF zr_aib_skilltp IN LOCAL MODE
      ENTITY skill UPDATE FIELDS ( status ) WITH VALUE #( FOR key IN keys ( %tky = key-%tky status = status ) ).
    READ ENTITIES OF zr_aib_skilltp IN LOCAL MODE
      ENTITY skill ALL FIELDS WITH CORRESPONDING #( keys ) RESULT result.
  ENDMETHOD.

  METHOD set_defaults.
    MODIFY ENTITIES OF zr_aib_skilltp IN LOCAL MODE
      ENTITY skill UPDATE FIELDS ( status )
      WITH VALUE #( FOR key IN keys ( %tky = key-%tky status = zif_aib_catalog=>status-draft ) ).
  ENDMETHOD.

  METHOD validate_skill.
    READ ENTITIES OF zr_aib_skilltp IN LOCAL MODE
      ENTITY skill ALL FIELDS WITH CORRESPONDING #( keys ) RESULT DATA(skills).
    LOOP AT skills INTO DATA(skill).
      APPEND VALUE #( %tky = skill-%tky %state_area = 'CHECK' ) TO reported-skill.
      TRY.
          zcl_aib_skills=>check( VALUE #( skill_name  = skill-skillname
                                          toolset     = skill-toolset
                                          status      = skill-status
                                          description = skill-description
                                          body        = skill-skilltext ) ).
        CATCH zcx_aib_tool INTO DATA(error).
          APPEND VALUE #( %tky = skill-%tky ) TO failed-skill.
          APPEND VALUE #( %tky        = skill-%tky
                          %state_area = 'CHECK'
                          %msg        = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-skill.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD record_changes.
    DATA(transport) = zcl_aib_transport=>get( ).
    IF transport->is_allowed( 'ZAIB_SKILL' ) = abap_false.
      APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                  text     = zcl_aib_transport=>not_recorded( ) ) TO reported-%other.
      RETURN.
    ENDIF.
    DATA rows TYPE STANDARD TABLE OF zaib_skill WITH EMPTY KEY.
    rows = VALUE #( FOR key IN keys ( skill_name = key-skillname ) ).
    TRY.
        DATA(request) = transport->record( table = 'ZAIB_SKILL' rows = rows ).
        APPEND NEW zcx_aib_message( severity = if_abap_behv_message=>severity-information
                                    text     = zcl_aib_transport=>recorded( request ) ) TO reported-%other.
      CATCH zcx_aib_tool INTO DATA(error).
        LOOP AT keys INTO DATA(failed_key).
          APPEND VALUE #( %tky = failed_key-%tky ) TO failed-skill.
          APPEND VALUE #( %tky = failed_key-%tky
                          %msg = NEW zcx_aib_message( text = error->get_text( ) ) ) TO reported-skill.
        ENDLOOP.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
