"! Only for abaplint, never installed: signature of a released SAP interface
INTERFACE if_bgmc_op_single_tx_uncontr PUBLIC.
  METHODS execute
    RAISING cx_bgmc_operation.
ENDINTERFACE.
