"! Handler for reading tools on custom entities. SOURCE = custom entity, fields are in ZAIB_TOOL_FIELD.
"! It calls the query class of the entity like the RAP framework does, but without an OData service.
"! There is no DCL for a custom entity: only the class checks authorizations. So it runs only the class
"! that a person has confirmed for this entity, see action confirmQueryClass in the maintenance app.
CLASS zcl_aib_tool_query DEFINITION PUBLIC INHERITING FROM zcl_aib_tool_view FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS class_name TYPE zaib_tool-class_name VALUE 'ZCL_AIB_TOOL_QUERY'.
  PROTECTED SECTION.
    METHODS read_rows REDEFINITION.
  PRIVATE SECTION.
    "! Only bound in unit tests
    DATA provider TYPE REF TO if_rap_query_provider.
    METHODS confirmed_class
      RETURNING VALUE(result) TYPE zaib_tool-query_class
      RAISING   zcx_aib_tool.
    METHODS create_provider
      IMPORTING query_class   TYPE zaib_tool-query_class
      RETURNING VALUE(result) TYPE REF TO if_rap_query_provider
      RAISING   zcx_aib_tool.
    "! A class that ignores the filter would show rows that nobody asked for
    METHODS check_filters
      IMPORTING filters     TYPE tt_filter
                rows        TYPE STANDARD TABLE
                query_class TYPE zaib_tool-query_class
      RAISING   zcx_aib_tool.
    METHODS matches
      IMPORTING filter        TYPE ty_filter
                value         TYPE any
      RETURNING VALUE(result) TYPE abap_bool.
ENDCLASS.
CLASS zcl_aib_tool_query IMPLEMENTATION.
  METHOD read_rows.
    DATA target TYPE REF TO data.
    FIELD-SYMBOLS <target> TYPE STANDARD TABLE.
    DATA(query_class) = confirmed_class( ).
    DATA(query) = create_provider( query_class ).
    CREATE DATA target LIKE rows.
    DATA(request) = NEW lcl_request( entity    = source
                                     filters   = CORRESPONDING #( filters )
                                     condition = condition( filters )
                                     elements  = lcl_response=>elements( target )
                                     row_limit = row_limit ).
    DATA(response) = NEW lcl_response( target ).
    TRY.
        query->select( io_request = request io_response = response ).
      CATCH cx_rap_query_prov_not_impl cx_rap_query_provider INTO DATA(query_error).
        " Written by the class for its callers, for example a missing authorization
        RAISE EXCEPTION NEW zcx_aib_tool( message = query_error->get_text( ) previous = query_error ).
      CATCH cx_root INTO DATA(error).
        IF request->tree_was_read = abap_true.
          RAISE EXCEPTION NEW zcx_aib_tool( message  = |{ query_class } reads the filter as a tree, a tool cannot offer that.|
                                            previous = error ).
        ENDIF.
        WHILE error->previous IS BOUND.
          error = error->previous. " the reason, not the exception around it
        ENDWHILE.
        RAISE EXCEPTION NEW zcx_aib_tool( message  = |{ query_class } ended with an error: { error->get_text( ) }|
                                          previous = error ).
    ENDTRY.
    IF response->is_set = abap_false.
      RAISE EXCEPTION NEW zcx_aib_tool( message = |{ query_class } returned no result.| ).
    ENDIF.
    ASSIGN target->* TO <target>.
    check_filters( filters = filters rows = <target> query_class = query_class ).
    rows = <target>.
  ENDMETHOD.

  METHOD confirmed_class.
    SELECT SINGLE FROM zaib_tool FIELDS query_class, query_source WHERE tool_name = @tool INTO @DATA(confirmed).
    IF sy-subrc <> 0 OR confirmed-query_class IS INITIAL OR confirmed-query_source <> source.
      RAISE EXCEPTION NEW zcx_aib_tool( message = |Nobody has confirmed the query class of { source }.| ).
    ENDIF.
    result = confirmed-query_class.
  ENDMETHOD.

  METHOD create_provider.
    IF provider IS BOUND.
      result = provider.
      RETURN.
    ENDIF.
    TRY.
        CREATE OBJECT result TYPE (query_class).
      CATCH cx_sy_create_object_error cx_sy_move_cast_error INTO DATA(error).
        RAISE EXCEPTION NEW zcx_aib_tool( message  = |{ query_class } is missing or not a query class.|
                                          previous = error ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_filters.
    LOOP AT rows ASSIGNING FIELD-SYMBOL(<row>).
      LOOP AT filters INTO DATA(filter).
        ASSIGN COMPONENT filter-field_name OF STRUCTURE <row> TO FIELD-SYMBOL(<value>).
        IF sy-subrc <> 0 OR matches( filter = filter value = <value> ) = abap_false.
          RAISE EXCEPTION NEW zcx_aib_tool(
            message = |{ query_class } returned rows that do not match the filter { filter-field_name }.| ).
        ENDIF.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD matches.
    DATA(text) = |{ value }|.
    DATA(limit) = filter-values[ 1 ].
    result = SWITCH #( filter-operator
      WHEN `>=` THEN xsdbool( text >= limit )
      WHEN `<=` THEN xsdbool( text <= limit )
      ELSE xsdbool( line_exists( filter-values[ table_line = text ] ) ) ).
  ENDMETHOD.
ENDCLASS.
