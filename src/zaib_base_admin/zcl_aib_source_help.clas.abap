"! Value help for the source of a tool, behind the custom entity ZI_AIB_ToolSourceVH. The handler class decides
"! what it lists: CDS views, custom entities or the local tool classes of the handler class.
CLASS zcl_aib_source_help DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
    "! Local classes that can be a tool, without the prefix LCL_: INVOICE_CHECK for lcl_invoice_check.
    "! Only classes with a superclass count, because a tool class inherits from ZCL_AIB_TOOL.
    METHODS tool_keys
      IMPORTING source_code   TYPE string
      RETURNING VALUE(result) TYPE string_table.
  PRIVATE SECTION.
    CONSTANTS max_rows TYPE i VALUE 1000.
    METHODS sources
      IMPORTING class_name    TYPE zaib_tool-class_name
                names         TYPE zcl_aib_service_reader=>tt_name_range
      RETURNING VALUE(result) TYPE zcl_aib_service_reader=>tt_name.
    METHODS own_sources
      IMPORTING class_name    TYPE zaib_tool-class_name
                names         TYPE zcl_aib_service_reader=>tt_name_range
      RETURNING VALUE(result) TYPE zcl_aib_service_reader=>tt_name.
ENDCLASS.
CLASS zcl_aib_source_help IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA class_name TYPE zaib_tool-class_name.
    DATA names TYPE zcl_aib_service_reader=>tt_name_range.
    DATA rows TYPE STANDARD TABLE OF zi_aib_toolsourcevh WITH EMPTY KEY.
    TRY.
        LOOP AT io_request->get_filter( )->get_as_ranges( ) INTO DATA(filter).
          CASE filter-name.
            WHEN 'CLASSNAME'.
              class_name = to_upper( VALUE #( filter-range[ 1 ]-low OPTIONAL ) ).
            WHEN 'SOURCENAME'.
              names = CORRESPONDING #( filter-range ).
          ENDCASE.
        ENDLOOP.
      CATCH cx_rap_query_filter_no_range.
        " A filter that is no list of values. The value help then shows more than asked for.
        CLEAR names.
    ENDTRY.
    " The search field sends its text in quotation marks
    DATA(search) = to_upper( condense( translate( val = io_request->get_search_expression( ) from = `"*` to = `` ) ) ).
    IF search IS NOT INITIAL AND names IS INITIAL.
      names = VALUE #( ( sign = 'I' option = 'CP' low = |*{ search }*| ) ).
    ENDIF.
    " Same right as for the tools themselves
    IF zcl_aib_admin=>may_maintain( ) = abap_true.
      rows = VALUE #( FOR source IN sources( class_name = class_name names = names )
                      ( sourcename = source-name classname = class_name description = source-description ) ).
    ENDIF.
    " SAP refuses the whole request if it asks for an order and nobody reads it
    DATA(order) = VALUE abap_sortorder_tab( FOR element IN io_request->get_sort_elements( )
                                            ( name = to_upper( element-element_name ) descending = element-descending ) ).
    IF order IS NOT INITIAL.
      SORT rows BY (order).
    ENDIF.
    IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
      io_response->set_total_number_of_records( lines( rows ) ).
    ENDIF.
    IF io_request->is_data_requested( ) = abap_false.
      RETURN.
    ENDIF.
    DATA(paging) = io_request->get_paging( ).
    DATA(offset) = CONV i( paging->get_offset( ) ).
    DATA(size) = paging->get_page_size( ).
    IF offset > 0.
      DELETE rows TO offset.
    ENDIF.
    IF size <> if_rap_query_paging=>page_size_unlimited.
      DELETE rows FROM CONV i( size ) + 1.
    ENDIF.
    io_response->set_data( rows ).
  ENDMETHOD.

  METHOD sources.
    " Thousands of SAP objects would fill the list before the first own one, so they only appear in a search
    DATA(wanted) = COND #( WHEN names IS NOT INITIAL
                           THEN names
                           ELSE VALUE zcl_aib_service_reader=>tt_name_range( sign = 'I' option = 'CP'
                                                                                 ( low = 'Z*' ) ( low = 'Y*' ) ) ).
    CASE class_name.
      WHEN zcl_aib_tool_check=>view_handler OR space.
        result = zcl_aib_service_reader=>get( )->entity_names( custom_entities = abap_false
                                                               names           = wanted
                                                               max_rows        = max_rows ).
      WHEN zcl_aib_tool_query=>class_name.
        result = zcl_aib_service_reader=>get( )->entity_names( custom_entities = abap_true
                                                               names           = wanted
                                                               max_rows        = max_rows ).
      WHEN OTHERS.
        result = own_sources( class_name = class_name names = names ).
    ENDCASE.
  ENDMETHOD.

  METHOD own_sources.
    result = VALUE #( FOR key IN tool_keys( zcl_aib_service_reader=>get( )->local_source( class_name ) )
                      ( name = key description = |LCL_{ key }| ) ).
    " Sources in use, also if the source code cannot be read
    SELECT FROM zaib_tool FIELDS DISTINCT source WHERE class_name = @class_name AND source <> ' ' INTO TABLE @DATA(used).
    LOOP AT used INTO DATA(tool).
      IF NOT line_exists( result[ name = tool-source ] ).
        APPEND VALUE #( name = tool-source description = |LCL_{ tool-source }| ) TO result.
      ENDIF.
    ENDLOOP.
    DELETE result WHERE name NOT IN names.
    SORT result BY name.
  ENDMETHOD.

  METHOD tool_keys.
    FIND ALL OCCURRENCES OF PCRE `(?im)^\s*class\s+lcl_(\w+)\s+definition\s([^.]*)\.` IN source_code RESULTS DATA(matches).
    LOOP AT matches INTO DATA(match).
      DATA(additions) = to_upper( substring( val = source_code
                                             off = match-submatches[ 2 ]-offset
                                             len = match-submatches[ 2 ]-length ) ).
      IF additions CS `INHERITING FROM` AND additions NS `ABSTRACT` AND additions NS `FOR TESTING`.
        APPEND to_upper( substring( val = source_code
                                    off = match-submatches[ 1 ]-offset
                                    len = match-submatches[ 1 ]-length ) ) TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
