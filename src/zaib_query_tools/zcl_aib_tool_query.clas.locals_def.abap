"! Everything a query class may ask for. A tool has no sorting, no search, no totals and no parameters.
CLASS lcl_request DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES if_rap_query_request.
    INTERFACES if_rap_query_filter.
    INTERFACES if_rap_query_paging.
    INTERFACES if_rap_query_aggregation.
    TYPES:
      BEGIN OF ty_filter,
        field_name TYPE zaib_tool_field-field_name,
        operator   TYPE string,
        values     TYPE string_table,
      END OF ty_filter,
      tt_filter TYPE STANDARD TABLE OF ty_filter WITH EMPTY KEY.
    DATA tree_was_read TYPE abap_bool READ-ONLY.
    METHODS constructor
      IMPORTING entity    TYPE csequence
                filters   TYPE tt_filter
                condition TYPE string
                elements  TYPE string_table
                row_limit TYPE i.
  PRIVATE SECTION.
    DATA entity TYPE string.
    DATA filters TYPE tt_filter.
    DATA condition TYPE string.
    DATA elements TYPE string_table.
    DATA row_limit TYPE i.
    "! Limits of one field belong into one range. Two ranges would mean: one of them is enough.
    METHODS between
      IMPORTING field_name    TYPE zaib_tool_field-field_name
      RETURNING VALUE(result) TYPE if_rap_query_filter=>ty_range_option.
ENDCLASS.

"! Takes over the rows, only with the fields of the tool
CLASS lcl_response DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES if_rap_query_response.
    DATA is_set TYPE abap_bool READ-ONLY.
    "! Names of the columns
    CLASS-METHODS elements
      IMPORTING target        TYPE REF TO data
      RETURNING VALUE(result) TYPE string_table.
    METHODS constructor
      IMPORTING target TYPE REF TO data.
  PRIVATE SECTION.
    DATA target TYPE REF TO data.
ENDCLASS.
