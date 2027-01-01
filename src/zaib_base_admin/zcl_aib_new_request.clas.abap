"! Run with F9 in ADT: gives you a customizing request for the maintenance app, if you have none.
"! Your requests for other things do not count, its description must start with AI Bridge.
"! The app cannot create it while saving, see ZCL_AIB_TRANSPORT.
CLASS zcl_aib_new_request DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.
CLASS zcl_aib_new_request IMPLEMENTATION.
  METHOD if_oo_adt_classrun~main.
    TRY.
        out->write( |The maintenance app records in request { zcl_aib_transport=>provide_request( ) }.| ).
      CATCH zcx_aib_tool INTO DATA(error).
        out->write( |ERROR: { error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
