"! One call of a tool in the background, for ZCL_AIB_TASK_STARTER
CLASS zcl_aib_task_run DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_bgmc_op_single_tx_uncontr.
    METHODS constructor
      IMPORTING task_id TYPE string.
  PRIVATE SECTION.
    DATA task_id TYPE string.
ENDCLASS.
CLASS zcl_aib_task_run IMPLEMENTATION.
  METHOD constructor.
    me->task_id = task_id.
  ENDMETHOD.

  METHOD if_bgmc_op_single_tx_uncontr~execute.
    " Every failure becomes the result of the call, so there is nothing to repeat
    zcl_aib_http=>create_invoker( )->run_task( task_id ).
  ENDMETHOD.
ENDCLASS.
