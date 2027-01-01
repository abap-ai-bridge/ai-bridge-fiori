"! Transaction control for entry points whose tools may change RAP business objects. Tools without RAP work with it too.
CLASS zcl_aib_rap_tx DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_aib_tx.
ENDCLASS.
CLASS zcl_aib_rap_tx IMPLEMENTATION.
  METHOD zif_aib_tx~save_log.
    COMMIT WORK.
  ENDMETHOD.

  METHOD zif_aib_tx~save.
    DATA failed TYPE abp_behv_response_tab.
    DATA reported TYPE abp_behv_response_tab.
    DATA saved TYPE abap_bool.
    " The block keeps the keys of late numbering, so that the tool can read them with CONVERT KEY
    COMMIT ENTITIES BEGIN RESPONSES FAILED failed REPORTED reported.
    saved = xsdbool( sy-subrc = 0 ).
    IF saved = abap_true AND after_save IS BOUND.
      after_save->execute( ).
    ENDIF.
    COMMIT ENTITIES END.
    IF saved = abap_false.
      RAISE EXCEPTION NEW zcx_aib_tool( message = zcl_aib_rap_response=>explain( failed   = failed
                                                                                reported = reported ) ).
    ENDIF.
  ENDMETHOD.

  METHOD zif_aib_tx~discard.
    " Also empties the buffers of the business objects, otherwise the commit of the audit would save them
    ROLLBACK ENTITIES.
  ENDMETHOD.
ENDCLASS.
