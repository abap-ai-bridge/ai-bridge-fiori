"! Superclass for a tool that works on a RAP business object, besides that like ZCL_AIB_TOOL.
"! RUN changes the object with MODIFY ENTITIES and hands the response to CHECK_RESPONSE. No COMMIT ENTITIES:
"! the call chain saves afterwards, and validations that fail then reach the client in the same way.
"! Never use IN LOCAL MODE or PRIVILEGED, otherwise the object does not check the authorizations of the user.
"! Redefine AFTER_SAVE with CONVERT KEY if the key is assigned while saving (late numbering).
CLASS zcl_aib_rap_tool DEFINITION PUBLIC INHERITING FROM zcl_aib_tool ABSTRACT CREATE PUBLIC.
  PROTECTED SECTION.
    "! Call it after every MODIFY ENTITIES and READ ENTITIES with what the statement returned.
    "! @parameter failed | FAILED of the statement
    "! @parameter reported | REPORTED of the statement, without it the client does not learn the reason
    "! @raising zcx_aib_tool | FAILED is not empty. The text has the messages of the object
    METHODS check_response FINAL
      IMPORTING failed   TYPE any
                reported TYPE any OPTIONAL
      RAISING   zcx_aib_tool.
ENDCLASS.
CLASS zcl_aib_rap_tool IMPLEMENTATION.
  METHOD check_response.
    IF failed IS INITIAL.
      RETURN.
    ENDIF.
    RAISE EXCEPTION NEW zcx_aib_tool( message = zcl_aib_rap_response=>explain( failed   = failed
                                                                              reported = reported ) ).
  ENDMETHOD.
ENDCLASS.
