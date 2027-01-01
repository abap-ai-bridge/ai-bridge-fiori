CLASS lcl_request IMPLEMENTATION.
  METHOD constructor.
    me->entity = entity.
    me->filters = filters.
    me->condition = condition.
    me->elements = elements.
    me->row_limit = row_limit.
  ENDMETHOD.

  METHOD if_rap_query_request~get_entity_id.
    rv_entity_id = entity.
  ENDMETHOD.

  METHOD if_rap_query_request~is_data_requested.
    rv_is_requested = abap_true.
  ENDMETHOD.

  METHOD if_rap_query_request~is_total_numb_of_rec_requested.
    rv_is_requested = abap_false.
  ENDMETHOD.

  METHOD if_rap_query_request~get_filter.
    ro_filter = me.
  ENDMETHOD.

  METHOD if_rap_query_request~get_paging.
    ro_paging = me.
  ENDMETHOD.

  METHOD if_rap_query_request~get_aggregation.
    ro_aggregation = me.
  ENDMETHOD.

  METHOD if_rap_query_request~get_sort_elements.
    CLEAR rt_sort_elements.
  ENDMETHOD.

  METHOD if_rap_query_request~get_parameters.
    CLEAR rt_parameters.
  ENDMETHOD.

  METHOD if_rap_query_request~get_search_expression.
    CLEAR rv_search_expression.
  ENDMETHOD.

  METHOD if_rap_query_request~get_requested_elements.
    rt_requested_elements = CORRESPONDING #( elements ).
  ENDMETHOD.

  METHOD if_rap_query_filter~get_as_ranges.
    LOOP AT filters INTO DATA(filter).
      IF line_exists( rt_ranges[ name = filter-field_name ] ).
        CONTINUE. " second limit of a range, BETWEEN has it already
      ENDIF.
      APPEND VALUE #( name = filter-field_name ) TO rt_ranges ASSIGNING FIELD-SYMBOL(<range>).
      IF filter-operator = `>=` OR filter-operator = `<=`.
        APPEND between( filter-field_name ) TO <range>-range.
        CONTINUE.
      ENDIF.
      LOOP AT filter-values INTO DATA(value).
        APPEND VALUE #( sign = 'I' option = 'EQ' low = value ) TO <range>-range.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD if_rap_query_filter~get_as_sql_string.
    rv_string = condition.
  ENDMETHOD.

  METHOD if_rap_query_filter~get_as_tree.
    CLEAR ro_tree.
    tree_was_read = abap_true.
  ENDMETHOD.

  METHOD if_rap_query_paging~get_offset.
    rv_offset = 0.
  ENDMETHOD.

  METHOD if_rap_query_paging~get_page_size.
    rv_page_size = row_limit.
  ENDMETHOD.

  METHOD if_rap_query_aggregation~get_aggregated_elements.
    CLEAR rt_aggregated_elements.
  ENDMETHOD.

  METHOD if_rap_query_aggregation~get_grouped_elements.
    CLEAR rt_grouped_elements.
  ENDMETHOD.

  METHOD between.
    DATA(from) = VALUE #( filters[ field_name = field_name operator = `>=` ]-values[ 1 ] OPTIONAL ).
    DATA(to) = VALUE #( filters[ field_name = field_name operator = `<=` ]-values[ 1 ] OPTIONAL ).
    result = COND #( WHEN to IS INITIAL THEN VALUE #( sign = 'I' option = 'GE' low = from )
                     WHEN from IS INITIAL THEN VALUE #( sign = 'I' option = 'LE' low = to )
                     ELSE VALUE #( sign = 'I' option = 'BT' low = from high = to ) ).
  ENDMETHOD.
ENDCLASS.

CLASS lcl_response IMPLEMENTATION.
  METHOD constructor.
    me->target = target.
  ENDMETHOD.

  METHOD elements.
    DATA(table_descr) = CAST cl_abap_tabledescr( cl_abap_typedescr=>describe_by_data_ref( target ) ).
    LOOP AT CAST cl_abap_structdescr( table_descr->get_table_line_type( ) )->components INTO DATA(component).
      APPEND CONV string( component-name ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD if_rap_query_response~set_data.
    FIELD-SYMBOLS <target> TYPE STANDARD TABLE.
    ASSIGN target->* TO <target>.
    MOVE-CORRESPONDING it_data TO <target>.
    is_set = abap_true.
  ENDMETHOD.

  METHOD if_rap_query_response~set_total_number_of_records.
    " Nobody asked for it, but many classes set it anyway
    RETURN.
  ENDMETHOD.
ENDCLASS.
