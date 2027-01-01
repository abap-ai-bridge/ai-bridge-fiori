"! Starts calls with the background processing framework (bgPF). They run as the same user.
CLASS zcl_aib_task_starter DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_aib_task_starter.
ENDCLASS.
CLASS zcl_aib_task_starter IMPLEMENTATION.
  METHOD zif_aib_task_starter~start.
    TRY.
        DATA(process) = cl_bgmc_process_factory=>get_default( )->create( ).
        process->set_name( `ABAP AI Bridge` ).
        " Uncontrolled: the invoker commits several times, for the audit and for the data
        process->set_operation_tx_uncontrolled( NEW zcl_aib_task_run( task_id ) ).
        process->save_for_execution( ). " starts with the next commit
      CATCH cx_bgmc INTO DATA(error).
        RAISE EXCEPTION NEW zcx_aib_tool( message = error->get_text( ) previous = error ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
