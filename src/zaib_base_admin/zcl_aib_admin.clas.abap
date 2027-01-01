"! Shared rules of the maintenance app
CLASS zcl_aib_admin DEFINITION PUBLIC ABSTRACT FINAL.
  PUBLIC SECTION.
    "! ZAIB_TOOL with activity 02. Without a toolset: is there any toolset the user may maintain?
    CLASS-METHODS may_maintain
      IMPORTING toolset       TYPE zaib_toolset-toolset OPTIONAL
      RETURNING VALUE(result) TYPE abap_bool.
    CLASS-METHODS not_allowed
      IMPORTING toolset       TYPE zaib_toolset-toolset
      RETURNING VALUE(result) TYPE string.
    "! ZAIB_ACC with activity 02. Without an access point: is there any the user may maintain?
    CLASS-METHODS may_maintain_access
      IMPORTING access_id     TYPE zaib_access-access_id OPTIONAL
      RETURNING VALUE(result) TYPE abap_bool.
    CLASS-METHODS access_not_allowed
      IMPORTING access_id     TYPE zaib_access-access_id
      RETURNING VALUE(result) TYPE string.
    "! Empty if the user may maintain the toolset of the tool. An unknown tool is an error of its own.
    CLASS-METHODS why_not_tool
      IMPORTING tool_name     TYPE zaib_tool-tool_name
      RETURNING VALUE(result) TYPE string.
    "! ZAIB_LOCK, separate from maintenance: locking in an emergency needs no other right.
    "! Without a kind: is there anything the user may lock or unlock?
    CLASS-METHODS may_lock
      IMPORTING unlock        TYPE abap_bool DEFAULT abap_false
                kind          TYPE zaib_lock-object_kind OPTIONAL
                name          TYPE zaib_lock-object_name OPTIONAL
      RETURNING VALUE(result) TYPE abap_bool.
    "! A view without access control shows all rows to every user. #MANDATORY makes the system refuse
    "! to read such a view, #CHECK does not. Tables have no annotation, so this also keeps them out.
    CLASS-METHODS is_protected
      IMPORTING view          TYPE zaib_tool-source
      RETURNING VALUE(result) TYPE abap_bool.
ENDCLASS.
CLASS zcl_aib_admin IMPLEMENTATION.
  METHOD may_maintain.
    IF toolset IS INITIAL.
      AUTHORITY-CHECK OBJECT 'ZAIB_TOOL'
        ID 'ZAIB_TSET' DUMMY
        ID 'ZAIB_TNAM' DUMMY
        ID 'ACTVT'     FIELD '02'.
    ELSE.
      AUTHORITY-CHECK OBJECT 'ZAIB_TOOL'
        ID 'ZAIB_TSET' FIELD toolset
        ID 'ZAIB_TNAM' DUMMY
        ID 'ACTVT'     FIELD '02'.
    ENDIF.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD not_allowed.
    result = |You may not maintain toolset { toolset }.|.
  ENDMETHOD.

  METHOD may_maintain_access.
    IF access_id IS INITIAL.
      AUTHORITY-CHECK OBJECT 'ZAIB_ACC'
        ID 'ZAIB_ANAM' DUMMY
        ID 'ACTVT'     FIELD '02'.
    ELSE.
      AUTHORITY-CHECK OBJECT 'ZAIB_ACC'
        ID 'ZAIB_ANAM' FIELD access_id
        ID 'ACTVT'     FIELD '02'.
    ENDIF.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD access_not_allowed.
    result = |You may not maintain access point { access_id }.|.
  ENDMETHOD.

  METHOD why_not_tool.
    SELECT SINGLE FROM zaib_tool FIELDS toolset WHERE tool_name = @tool_name INTO @DATA(toolset).
    IF sy-subrc = 0 AND may_maintain( toolset ) = abap_false.
      result = not_allowed( toolset ).
    ENDIF.
  ENDMETHOD.

  METHOD may_lock.
    DATA name_upper TYPE zaib_lock-object_name.
    DATA activity TYPE c LENGTH 2 VALUE '05'.
    IF unlock = abap_true.
      activity = '95'.
    ENDIF.
    IF kind IS INITIAL.
      AUTHORITY-CHECK OBJECT 'ZAIB_LOCK'
        ID 'ZAIB_LKIN' DUMMY
        ID 'ZAIB_LNAM' DUMMY
        ID 'ACTVT'     FIELD activity.
    ELSE.
      " PFCG stores values in upper case, tool names are lower case
      name_upper = to_upper( name ).
      AUTHORITY-CHECK OBJECT 'ZAIB_LOCK'
        ID 'ZAIB_LKIN' FIELD kind
        ID 'ZAIB_LNAM' FIELD name_upper
        ID 'ACTVT'     FIELD activity.
    ENDIF.
    result = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD is_protected.
    DATA value TYPE string.
    IF view IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        DATA(annotation) = xco_cp_cds=>annotations->direct->of( xco_cp_cds=>entity( to_upper( view ) )
          )->pick( 'ACCESSCONTROL.AUTHORIZATIONCHECK' ).
        IF annotation IS BOUND.
          annotation->get_value( )->write_to( REF #( value ) ).
        ENDIF.
      CATCH cx_root.
        " Not a CDS entity
        CLEAR value.
    ENDTRY.
    result = xsdbool( value CS 'MANDATORY' ).
  ENDMETHOD.
ENDCLASS.
