"! Without it the tests would write into a real request
CLASS ltd_transport DEFINITION FOR TESTING FINAL.
  PUBLIC SECTION.
    INTERFACES zif_aib_transport.
ENDCLASS.
CLASS ltd_transport IMPLEMENTATION.
  METHOD zif_aib_transport~is_editable.
    result = abap_true.
  ENDMETHOD.
  METHOD zif_aib_transport~is_allowed.
    result = abap_true.
  ENDMETHOD.
  METHOD zif_aib_transport~record.
    result = `TEST`.
  ENDMETHOD.
ENDCLASS.

"! From an empty configuration to one the agent accepts. The tables are doubles.
"! The tester needs ZAIB_CONN and ZAIB_ACC with activity 02 for all names.
CLASS ltcl_admin DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA cds_environment TYPE REF TO if_cds_test_environment.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! These return an empty text if everything was saved
    METHODS create_connection
      IMPORTING id            TYPE zaib_llm_conn-conn_id DEFAULT 'C1'
                destination   TYPE zaib_llm_conn-dest_name DEFAULT 'DEST'
                release       TYPE abap_bool DEFAULT abap_true
      RETURNING VALUE(result) TYPE string.
    METHODS create_model
      IMPORTING connection    TYPE zaib_llm_conn-conn_id DEFAULT 'C1'
      RETURNING VALUE(result) TYPE string.
    METHODS create_process
      IMPORTING process       TYPE zaib_process-access_id DEFAULT 'P1'
                model         TYPE zaib_process-model_alias DEFAULT 'STANDARD'
      RETURNING VALUE(result) TYPE string.
    METHODS agent_reads_configuration FOR TESTING RAISING zcx_aib_llm.
    METHODS connection_starts_as_draft FOR TESTING.
    METHODS release_needs_destination FOR TESTING.
    METHODS lower_case_is_rejected FOR TESTING.
    METHODS model_needs_connection FOR TESTING.
    METHODS process_needs_model FOR TESTING.
    METHODS server_is_no_process FOR TESTING.
    METHODS used_entries_are_not_deleted FOR TESTING.
ENDCLASS.
CLASS ltcl_admin IMPLEMENTATION.
  METHOD class_setup.
    cds_environment = cl_cds_test_environment=>create_for_multiple_cds( VALUE #(
      ( i_for_entity = 'ZR_AIB_CONNECTIONTP' ) ( i_for_entity = 'ZR_AIB_MODELTP' ) ( i_for_entity = 'ZR_AIB_PROCESSTP' ) ) ).
    cds_environment->enable_double_redirection( ).
    sql_environment = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZAIB_ACCESS' ) ( 'ZAIB_D_CONN' ) ( 'ZAIB_D_MODEL' ) ( 'ZAIB_D_PROCESS' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    sql_environment->destroy( ).
    cds_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    zcl_aib_transport=>inject( NEW ltd_transport( ) ).
    cds_environment->clear_doubles( ).
    sql_environment->clear_doubles( ).
    INSERT zaib_access FROM @( VALUE #( access_id = 'P1' kind = 'P' status = 'R' ) ).
    INSERT zaib_access FROM @( VALUE #( access_id = 'SERVER' status = 'R' ) ).
  ENDMETHOD.
  METHOD teardown.
    zcl_aib_transport=>inject( ).
    ROLLBACK ENTITIES.
  ENDMETHOD.
  METHOD create_connection.
    MODIFY ENTITIES OF zr_aib_connectiontp
      ENTITY connection CREATE FIELDS ( connectionid apiformat destination authmode )
      WITH VALUE #( ( %cid = 'C' connectionid = id apiformat = 'A' destination = destination authmode = 'K' ) ).
    IF release = abap_true.
      MODIFY ENTITIES OF zr_aib_connectiontp
        ENTITY connection EXECUTE release FROM VALUE #( ( connectionid = id ) ).
    ENDIF.
    COMMIT ENTITIES RESPONSE OF zr_aib_connectiontp FAILED DATA(failed) REPORTED DATA(reported).
    IF failed-connection IS NOT INITIAL.
      result = `failed`.
      LOOP AT reported-connection INTO DATA(message) WHERE %msg IS BOUND.
        result = message-%msg->if_message~get_text( ).
      ENDLOOP.
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.
  METHOD create_model.
    MODIFY ENTITIES OF zr_aib_modeltp
      ENTITY model CREATE FIELDS ( modelalias connectionid modelid )
      WITH VALUE #( ( %cid = 'M' modelalias = 'STANDARD' connectionid = connection modelid = 'some-model' ) ).
    COMMIT ENTITIES RESPONSE OF zr_aib_modeltp FAILED DATA(failed) REPORTED DATA(reported).
    IF failed-model IS NOT INITIAL.
      result = `failed`.
      LOOP AT reported-model INTO DATA(message) WHERE %msg IS BOUND.
        result = message-%msg->if_message~get_text( ).
      ENDLOOP.
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.
  METHOD create_process.
    MODIFY ENTITIES OF zr_aib_processtp
      ENTITY process CREATE FIELDS ( processid modelalias maxsteps )
      WITH VALUE #( ( %cid = 'P' processid = process modelalias = model maxsteps = 3 ) ).
    COMMIT ENTITIES RESPONSE OF zr_aib_processtp FAILED DATA(failed) REPORTED DATA(reported).
    IF failed-process IS NOT INITIAL.
      result = `failed`.
      LOOP AT reported-process INTO DATA(message) WHERE %msg IS BOUND.
        result = message-%msg->if_message~get_text( ).
      ENDLOOP.
      ROLLBACK ENTITIES.
    ENDIF.
  ENDMETHOD.

  METHOD agent_reads_configuration.
    DATA store TYPE REF TO zif_aib_agent_store.
    cl_abap_unit_assert=>assert_initial( create_connection( ) ).
    cl_abap_unit_assert=>assert_initial( create_model( ) ).
    cl_abap_unit_assert=>assert_initial( create_process( ) ).
    store = NEW zcl_aib_agent_store( ).
    DATA(config) = store->read_config( 'P1' ).
    cl_abap_unit_assert=>assert_equals( act = config-process-max_steps exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = config-model-model_id exp = 'some-model' ).
    cl_abap_unit_assert=>assert_equals( act = config-connection-dest_name exp = 'DEST' ).
  ENDMETHOD.
  METHOD connection_starts_as_draft.
    cl_abap_unit_assert=>assert_initial( create_connection( destination = '' release = abap_false ) ).
    SELECT SINGLE FROM zaib_llm_conn FIELDS status, last_changed_by WHERE conn_id = 'C1' INTO @DATA(row).
    cl_abap_unit_assert=>assert_equals( act = row-status exp = zif_aib_catalog=>status-draft ).
    cl_abap_unit_assert=>assert_equals( act = row-last_changed_by exp = sy-uname ).
  ENDMETHOD.
  METHOD release_needs_destination.
    cl_abap_unit_assert=>assert_char_cp( act = create_connection( destination = '' ) exp = `Destination is mandatory*` ).
  ENDMETHOD.
  METHOD lower_case_is_rejected.
    cl_abap_unit_assert=>assert_not_initial( create_connection( id = 'Test' ) ).
  ENDMETHOD.
  METHOD model_needs_connection.
    cl_abap_unit_assert=>assert_char_cp( act = create_model( 'MISSING' ) exp = `*MISSING does not exist*` ).
  ENDMETHOD.
  METHOD process_needs_model.
    cl_abap_unit_assert=>assert_char_cp( act = create_process( model = 'MISSING' ) exp = `*MISSING does not exist*` ).
  ENDMETHOD.
  METHOD server_is_no_process.
    cl_abap_unit_assert=>assert_char_cp( act = create_process( process = 'SERVER' ) exp = `*kind process*` ).
  ENDMETHOD.
  METHOD used_entries_are_not_deleted.
    cl_abap_unit_assert=>assert_initial( create_connection( release = abap_false ) ).
    cl_abap_unit_assert=>assert_initial( create_model( ) ).
    cl_abap_unit_assert=>assert_initial( create_process( ) ).
    MODIFY ENTITIES OF zr_aib_connectiontp
      ENTITY connection DELETE FROM VALUE #( ( connectionid = 'C1' ) ) FAILED DATA(connection_failed).
    cl_abap_unit_assert=>assert_not_initial( connection_failed-connection ).
    MODIFY ENTITIES OF zr_aib_modeltp
      ENTITY model DELETE FROM VALUE #( ( modelalias = 'STANDARD' ) ) FAILED DATA(model_failed).
    cl_abap_unit_assert=>assert_not_initial( model_failed-model ).
  ENDMETHOD.
ENDCLASS.
