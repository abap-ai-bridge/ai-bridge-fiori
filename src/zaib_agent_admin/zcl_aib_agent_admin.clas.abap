"! Rules of the maintenance app for connections, models and process settings.
"! The checks return a message, empty if everything is fine.
CLASS zcl_aib_agent_admin DEFINITION PUBLIC ABSTRACT FINAL.
  PUBLIC SECTION.
    "! ZAIB_CONN with activity 02, also for the models of a connection.
    "! Without a connection: is there any the user may maintain?
    CLASS-METHODS may_maintain_connection
      IMPORTING connection    TYPE zaib_llm_conn-conn_id OPTIONAL
      RETURNING VALUE(result) TYPE abap_bool.
    "! ZAIB_ACC with activity 02, the same as for the access point in the maintenance app of the tool base
    CLASS-METHODS may_maintain_process
      IMPORTING process       TYPE zaib_process-access_id OPTIONAL
      RETURNING VALUE(result) TYPE abap_bool.
    CLASS-METHODS not_allowed
      IMPORTING name          TYPE csequence
      RETURNING VALUE(result) TYPE string.
    CLASS-METHODS check_connection
      IMPORTING row           TYPE zaib_llm_conn
      RETURNING VALUE(result) TYPE string.
    CLASS-METHODS check_model
      IMPORTING row           TYPE zaib_llm_model
      RETURNING VALUE(result) TYPE string.
    CLASS-METHODS check_process
      IMPORTING row           TYPE zaib_process
      RETURNING VALUE(result) TYPE string.
  PRIVATE SECTION.
    CLASS-METHODS is_id
      IMPORTING id            TYPE csequence
      RETURNING VALUE(result) TYPE abap_bool.
ENDCLASS.
CLASS zcl_aib_agent_admin IMPLEMENTATION.
  METHOD may_maintain_connection.
    IF connection IS INITIAL.
      AUTHORITY-CHECK OBJECT 'ZAIB_CONN'
        ID 'ZAIB_CNAM' DUMMY
        ID 'ACTVT'     FIELD '02'.
    ELSE.
      AUTHORITY-CHECK OBJECT 'ZAIB_CONN'
        ID 'ZAIB_CNAM' FIELD connection
        ID 'ACTVT'     FIELD '02'.
    ENDIF.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD may_maintain_process.
    IF process IS INITIAL.
      AUTHORITY-CHECK OBJECT 'ZAIB_ACC'
        ID 'ZAIB_ANAM' DUMMY
        ID 'ACTVT'     FIELD '02'.
    ELSE.
      AUTHORITY-CHECK OBJECT 'ZAIB_ACC'
        ID 'ZAIB_ANAM' FIELD process
        ID 'ACTVT'     FIELD '02'.
    ENDIF.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD not_allowed.
    result = |You may not maintain { name }.|.
  ENDMETHOD.

  METHOD check_connection.
    IF is_id( row-conn_id ) = abap_false.
      result = `Connection: only A to Z, 0 to 9 and _ are allowed.`.
    ELSEIF row-timeout_sec < 0.
      result = `The timeout must not be negative.`.
    ELSEIF row-url_path IS NOT INITIAL AND row-url_path(1) <> '/'.
      result = `The path must start with /.`.
    ELSEIF row-status <> zif_aib_catalog=>status-released.
      RETURN. " only a released connection is used, a draft may have gaps
    ELSEIF row-dest_name IS INITIAL.
      result = `Destination is mandatory.`.
    ELSEIF row-api_format <> zif_aib_llm_factory=>api_format-anthropic
        AND row-api_format <> zif_aib_llm_factory=>api_format-openai.
      result = |Format { row-api_format } does not exist.|.
    ELSEIF row-auth_mode <> zif_aib_llm_transport=>auth_mode-own_key
        AND row-auth_mode <> zif_aib_llm_transport=>auth_mode-destination.
      result = |Sign-in { row-auth_mode } does not exist.|.
    ENDIF.
  ENDMETHOD.

  METHOD check_model.
    IF is_id( row-model_alias ) = abap_false.
      result = `Model alias: only A to Z, 0 to 9 and _ are allowed.`.
      RETURN.
    ELSEIF row-model_id IS INITIAL.
      result = `The model ID of the provider is mandatory.`.
      RETURN.
    ELSEIF row-max_output < 0.
      result = `Maximum output must not be negative.`.
      RETURN.
    ENDIF.
    SELECT SINGLE FROM zaib_llm_conn FIELDS @abap_true WHERE conn_id = @row-conn_id INTO @DATA(is_known).
    IF is_known = abap_false.
      result = |Connection { row-conn_id } does not exist.|.
    ENDIF.
  ENDMETHOD.

  METHOD check_process.
    IF row-max_steps < 0 OR row-max_tokens < 0.
      result = `Limits must not be negative.`.
      RETURN.
    ENDIF.
    SELECT SINGLE FROM zaib_access FIELDS @abap_true
      WHERE access_id = @row-access_id AND kind = @zif_aib_catalog=>kind-process INTO @DATA(is_process).
    IF is_process = abap_false.
      result = |{ row-access_id } is not an access point of kind process.|.
      RETURN.
    ENDIF.
    SELECT SINGLE FROM zaib_llm_model FIELDS @abap_true WHERE model_alias = @row-model_alias INTO @DATA(is_known).
    IF is_known = abap_false.
      result = |Model alias { row-model_alias } does not exist.|.
    ENDIF.
  ENDMETHOD.

  METHOD is_id.
    DATA(text) = CONV string( id ).
    result = xsdbool( text IS NOT INITIAL AND text CO `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_` ).
  ENDMETHOD.
ENDCLASS.
