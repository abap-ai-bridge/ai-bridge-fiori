"! Turns FAILED and REPORTED of a RAP business object into one text for the client.
"! Works for every business object: with the typed responses (one table per entity) and with the
"! ones of COMMIT ENTITIES RESPONSES, which hold references to these tables.
CLASS zcl_aib_rap_response DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! The error messages. Without any the reasons in FAILED, without these the other messages.
    CLASS-METHODS explain
      IMPORTING failed        TYPE any
                reported      TYPE any OPTIONAL
      RETURNING VALUE(result) TYPE string.
  PRIVATE SECTION.
    DATA errors TYPE string_table.
    DATA causes TYPE string_table.
    DATA other_messages TYPE string_table.
    METHODS collect
      IMPORTING data TYPE any.
    METHODS collect_row
      IMPORTING row TYPE any.
    METHODS add_message
      IMPORTING reference TYPE any.
    METHODS add_cause
      IMPORTING cause TYPE any.
    "! The same message often comes once per field or instance
    METHODS add
      IMPORTING text  TYPE string
      CHANGING  texts TYPE string_table.
ENDCLASS.
CLASS zcl_aib_rap_response IMPLEMENTATION.
  METHOD explain.
    DATA(response) = NEW zcl_aib_rap_response( ).
    response->collect( failed ).
    response->collect( reported ).
    DATA(texts) = COND #( WHEN response->errors IS NOT INITIAL THEN response->errors
                          WHEN response->causes IS NOT INITIAL THEN response->causes
                          ELSE response->other_messages ).
    result = concat_lines_of( table = texts sep = ` ` ).
    IF result IS INITIAL.
      result = `The business object refused the change without a reason.`.
    ENDIF.
  ENDMETHOD.

  METHOD collect.
    FIELD-SYMBOLS <table> TYPE ANY TABLE.
    FIELD-SYMBOLS <line> TYPE any.
    FIELD-SYMBOLS <target> TYPE any.
    DATA reference TYPE REF TO data.
    DATA(type) = cl_abap_typedescr=>describe_by_data( data ).
    CASE type->type_kind.
      WHEN cl_abap_typedescr=>typekind_table.
        ASSIGN data TO <table>.
        LOOP AT <table> ASSIGNING <line>.
          collect( <line> ).
        ENDLOOP.
      WHEN cl_abap_typedescr=>typekind_struct1 OR cl_abap_typedescr=>typekind_struct2.
        collect_row( data ).
      WHEN cl_abap_typedescr=>typekind_oref.
        add_message( data ).
      WHEN cl_abap_typedescr=>typekind_dref.
        reference ?= data.
        IF reference IS BOUND.
          ASSIGN reference->* TO <target>.
          collect( <target> ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

  METHOD collect_row.
    FIELD-SYMBOLS <component> TYPE any.
    FIELD-SYMBOLS <cause> TYPE any.
    " A row of REPORTED
    ASSIGN COMPONENT '%MSG' OF STRUCTURE row TO <component>.
    IF sy-subrc = 0.
      add_message( <component> ).
      RETURN.
    ENDIF.
    " A row of FAILED
    ASSIGN COMPONENT '%FAIL' OF STRUCTURE row TO <component>.
    IF sy-subrc = 0.
      ASSIGN COMPONENT 'CAUSE' OF STRUCTURE <component> TO <cause>.
      IF sy-subrc = 0.
        add_cause( <cause> ).
      ENDIF.
      RETURN.
    ENDIF.
    " The response itself, with one table per entity, or a row that refers to such a table
    DO.
      ASSIGN COMPONENT sy-index OF STRUCTURE row TO <component>.
      IF sy-subrc <> 0.
        EXIT.
      ENDIF.
      collect( <component> ).
    ENDDO.
  ENDMETHOD.

  METHOD add_message.
    DATA message TYPE REF TO object.
    message ?= reference.
    IF message IS NOT INSTANCE OF if_abap_behv_message.
      RETURN. " also an empty reference, such rows only delete older messages
    ENDIF.
    DATA(behavior_message) = CAST if_abap_behv_message( message ).
    DATA(text) = behavior_message->if_message~get_text( ).
    IF behavior_message->m_severity = if_abap_behv_message=>severity-error.
      add( EXPORTING text = text CHANGING texts = errors ).
    ELSE.
      add( EXPORTING text = text CHANGING texts = other_messages ).
    ENDIF.
  ENDMETHOD.

  METHOD add_cause.
    DATA(text) = ``.
    CASE cause.
      WHEN if_abap_behv=>cause-unauthorized.
        text = `You are not authorized for this.`.
      WHEN if_abap_behv=>cause-not_found.
        text = `The object was not found.`.
      WHEN if_abap_behv=>cause-locked.
        text = `The object is locked by somebody else, try again later.`.
      WHEN if_abap_behv=>cause-disabled.
        text = `This is not possible in the current state of the object.`.
      WHEN if_abap_behv=>cause-readonly.
        text = `The field cannot be changed.`.
      WHEN if_abap_behv=>cause-conflict.
        text = `The object was changed in the meantime.`.
      WHEN OTHERS.
        RETURN.
    ENDCASE.
    add( EXPORTING text = text CHANGING texts = causes ).
  ENDMETHOD.

  METHOD add.
    DATA(sentence) = condense( text ).
    IF sentence IS INITIAL.
      RETURN.
    ENDIF.
    IF substring( val = sentence off = strlen( sentence ) - 1 ) NA `.!?`.
      sentence = |{ sentence }.|.
    ENDIF.
    IF NOT line_exists( texts[ table_line = sentence ] ).
      APPEND sentence TO texts.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
