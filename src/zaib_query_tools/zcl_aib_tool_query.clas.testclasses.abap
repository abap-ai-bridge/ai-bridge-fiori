"! SAP's exception classes for query classes are abstract
CLASS ltx_query DEFINITION INHERITING FROM cx_rap_query_provider FINAL FOR TESTING.
ENDCLASS.

"! Query class of a test: answers with the rows that the test gives it and remembers the request.
CLASS ltd_query DEFINITION FOR TESTING FINAL.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
    TYPES tt_row TYPE STANDARD TABLE OF zaib_tool WITH EMPTY KEY.
    DATA rows TYPE tt_row.
    DATA sets_data TYPE abap_bool VALUE abap_true.
    DATA reads_tree TYPE abap_bool.
    DATA raises_error TYPE abap_bool.
    DATA ranges TYPE if_rap_query_filter=>tt_name_range_pairs READ-ONLY.
    DATA condition TYPE string READ-ONLY.
    DATA page_size TYPE int8 READ-ONLY.
    DATA elements TYPE if_rap_query_request=>tt_requested_elements READ-ONLY.
ENDCLASS.
CLASS ltd_query IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    IF raises_error = abap_true.
      RAISE EXCEPTION TYPE ltx_query.
    ENDIF.
    DATA(filter) = io_request->get_filter( ).
    IF reads_tree = abap_true.
      DATA(tree) = filter->get_as_tree( ).
      tree->get_root_node( ).
    ENDIF.
    TRY.
        ranges = filter->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        cl_abap_unit_assert=>fail( ).
    ENDTRY.
    condition = filter->get_as_sql_string( ).
    page_size = io_request->get_paging( )->get_page_size( ).
    elements = io_request->get_requested_elements( ).
    cl_abap_unit_assert=>assert_initial( io_request->get_aggregation( )->get_grouped_elements( ) ).
    IF sets_data = abap_true.
      io_response->set_data( rows ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.

"! The table ZAIB_TOOL stands for a custom entity: the handler only needs a structure with this name.
CLASS ltcl_query DEFINITION DEFERRED.
CLASS zcl_aib_tool_query DEFINITION LOCAL FRIENDS ltcl_query.
CLASS ltcl_query DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    CLASS-DATA sql_environment TYPE REF TO if_osql_test_environment.
    DATA query TYPE REF TO ltd_query.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS answer
      IMPORTING args          TYPE string
                max_rows      TYPE i DEFAULT 5
      RETURNING VALUE(result) TYPE string.
    METHODS returns_rows FOR TESTING.
    METHODS passes_one_value FOR TESTING.
    METHODS passes_list FOR TESTING.
    METHODS passes_both_limits FOR TESTING.
    METHODS passes_one_limit FOR TESTING.
    METHODS cuts_too_many_rows FOR TESTING.
    METHODS rejects_ignored_filter FOR TESTING.
    METHODS rejects_ignored_limit FOR TESTING.
    METHODS rejects_missing_result FOR TESTING.
    METHODS explains_filter_tree FOR TESTING.
    METHODS passes_error_text FOR TESTING.
    METHODS needs_confirmation FOR TESTING.
    METHODS needs_confirmation_of_entity FOR TESTING.
    METHODS unknown_class FOR TESTING.
ENDCLASS.
CLASS ltcl_query IMPLEMENTATION.
  METHOD class_setup.
    sql_environment = cl_osql_test_environment=>create(
      i_dependency_list = VALUE #( ( 'ZAIB_TOOL' ) ( 'ZAIB_TOOL_FIELD' ) ) ).
  ENDMETHOD.
  METHOD class_teardown.
    sql_environment->destroy( ).
  ENDMETHOD.
  METHOD setup.
    sql_environment->clear_doubles( ).
    query = NEW #( ).
    query->rows = VALUE #( ( tool_name = 'a1' toolset = 'SALES' status = 'R' ) ).
    INSERT zaib_tool FROM @( VALUE #( tool_name = 'test_query' class_name = zcl_aib_tool_query=>class_name source = 'ZAIB_TOOL'
                                      query_class = 'ZCL_AIB_NONE' query_source = 'ZAIB_TOOL' ) ).
    INSERT zaib_tool_field FROM TABLE @( VALUE #(
      tool_name = 'test_query'
      ( field_name = 'TOOLSET'   pos = 10 json_name = 'toolset' role = 'R' )
      ( field_name = 'TOOL_NAME' pos = 20 json_name = 'name'    role = 'O' filter_kind = 'R' )
      ( field_name = 'STATUS'    pos = 30 json_name = 'status'  role = 'O' filter_kind = 'L' ) ) ).
  ENDMETHOD.
  METHOD answer.
    DATA(cut) = NEW zcl_aib_tool_query( ).
    cut->provider = query.
    cut->zif_aib_tool_config~configure( tool = 'test_query' source = 'ZAIB_TOOL' ).
    TRY.
        result = cut->zif_aib_tool~execute( VALUE #( args_json = args max_rows = max_rows ) )-json.
      CATCH zcx_aib_tool INTO DATA(error).
        result = error->get_text( ).
    ENDTRY.
  ENDMETHOD.

  METHOD returns_rows.
    cl_abap_unit_assert=>assert_equals(
      act = answer( `{"toolset":"SALES"}` )
      exp = `{"rows":[{"toolset":"SALES","name":"a1","status":"R"}],"truncated":false}` ).
    cl_abap_unit_assert=>assert_equals( act = query->page_size exp = 6 ).
    cl_abap_unit_assert=>assert_equals( act = lines( query->elements ) exp = 3 ).
  ENDMETHOD.
  METHOD passes_one_value.
    answer( `{"toolset":"SALES"}` ).
    cl_abap_unit_assert=>assert_equals( act = query->condition exp = `TOOLSET = 'SALES'` ).
    cl_abap_unit_assert=>assert_equals( act = lines( query->ranges ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = query->ranges[ 1 ]-name exp = 'TOOLSET' ).
    DATA(range) = query->ranges[ 1 ]-range[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = |{ range-sign }{ range-option } { range-low }| exp = `IEQ SALES` ).
  ENDMETHOD.
  METHOD passes_list.
    answer( `{"toolset":"SALES","status":["R","D"]}` ).
    cl_abap_unit_assert=>assert_equals( act = query->condition exp = `TOOLSET = 'SALES' AND STATUS IN ( 'R', 'D' )` ).
    cl_abap_unit_assert=>assert_equals( act = lines( query->ranges[ name = 'STATUS' ]-range ) exp = 2 ).
  ENDMETHOD.
  METHOD passes_both_limits.
    answer( `{"toolset":"SALES","nameTo":"a9","nameFrom":"a0"}` ).
    cl_abap_unit_assert=>assert_equals( act = lines( query->ranges[ name = 'TOOL_NAME' ]-range ) exp = 1 ).
    DATA(range) = query->ranges[ name = 'TOOL_NAME' ]-range[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = |{ range-option } { range-low } { range-high }| exp = `BT a0 a9` ).
  ENDMETHOD.
  METHOD passes_one_limit.
    answer( `{"toolset":"SALES","nameTo":"a9"}` ).
    DATA(range) = query->ranges[ name = 'TOOL_NAME' ]-range[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = |{ range-option } { range-low }| exp = `LE a9` ).
  ENDMETHOD.
  METHOD cuts_too_many_rows.
    " A class that ignores the paging
    query->rows = VALUE #( toolset = 'SALES'
                           ( tool_name = 'a1' ) ( tool_name = 'a2' ) ( tool_name = 'a3' ) ( tool_name = 'a4' ) ).
    DATA(json) = answer( args = `{"toolset":"SALES"}` max_rows = 2 ).
    cl_abap_unit_assert=>assert_char_cp( act = json exp = `*"a2"*"truncated":true}` ).
    cl_abap_unit_assert=>assert_char_np( act = json exp = `*"a3"*` ).
  ENDMETHOD.
  METHOD rejects_ignored_filter.
    cl_abap_unit_assert=>assert_char_cp( act = answer( `{"toolset":"HR"}` ) exp = `*do not match the filter TOOLSET.` ).
  ENDMETHOD.
  METHOD rejects_ignored_limit.
    cl_abap_unit_assert=>assert_char_cp( act = answer( `{"toolset":"SALES","nameFrom":"b"}` )
                                         exp = `*do not match the filter TOOL_NAME.` ).
  ENDMETHOD.
  METHOD rejects_missing_result.
    query->sets_data = abap_false.
    cl_abap_unit_assert=>assert_char_cp( act = answer( `{"toolset":"SALES"}` ) exp = `*returned no result.` ).
  ENDMETHOD.
  METHOD explains_filter_tree.
    query->reads_tree = abap_true.
    cl_abap_unit_assert=>assert_char_cp( act = answer( `{"toolset":"SALES"}` ) exp = `*reads the filter as a tree*` ).
  ENDMETHOD.
  METHOD passes_error_text.
    query->raises_error = abap_true.
    cl_abap_unit_assert=>assert_char_cp( act = answer( `{"toolset":"SALES"}` )
                                         exp = |*{ NEW ltx_query( )->get_text( ) }*| ).
  ENDMETHOD.
  METHOD needs_confirmation.
    UPDATE zaib_tool SET query_class = ' ' WHERE tool_name = 'test_query'.
    cl_abap_unit_assert=>assert_char_cp( act = answer( `{"toolset":"SALES"}` ) exp = `Nobody has confirmed*` ).
  ENDMETHOD.
  METHOD needs_confirmation_of_entity.
    UPDATE zaib_tool SET query_source = 'ZAIB_TOOLSET' WHERE tool_name = 'test_query'.
    cl_abap_unit_assert=>assert_char_cp( act = answer( `{"toolset":"SALES"}` ) exp = `Nobody has confirmed*` ).
  ENDMETHOD.
  METHOD unknown_class.
    CLEAR query.
    cl_abap_unit_assert=>assert_char_cp( act = answer( `{"toolset":"SALES"}` ) exp = `ZCL_AIB_NONE is missing*` ).
  ENDMETHOD.
ENDCLASS.
