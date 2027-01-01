"! Runs only in the system. The structures look like the responses of a business object with two entities.
CLASS ltcl_response DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_fail,
        cause LIKE if_abap_behv=>cause-locked,
      END OF ty_fail,
      BEGIN OF ty_failed_row,
        number TYPE c LENGTH 10,
        %fail  TYPE ty_fail,
      END OF ty_failed_row,
      tt_failed TYPE STANDARD TABLE OF ty_failed_row WITH EMPTY KEY,
      BEGIN OF ty_reported_row,
        number TYPE c LENGTH 10,
        %msg   TYPE REF TO if_abap_behv_message,
      END OF ty_reported_row,
      tt_reported TYPE STANDARD TABLE OF ty_reported_row WITH EMPTY KEY,
      tt_message  TYPE STANDARD TABLE OF REF TO if_abap_behv_message WITH EMPTY KEY.
    DATA:
      BEGIN OF failed,
        order TYPE tt_failed,
        item  TYPE tt_failed,
      END OF failed,
      BEGIN OF reported,
        order  TYPE tt_reported,
        item   TYPE tt_reported,
        %other TYPE tt_message,
      END OF reported.
    METHODS error
      IMPORTING text          TYPE string
      RETURNING VALUE(result) TYPE REF TO if_abap_behv_message.
    METHODS assert
      IMPORTING exp TYPE string.
    METHODS messages_of_all_entities FOR TESTING.
    METHODS error_before_information FOR TESTING.
    METHODS cause_without_message FOR TESTING.
    METHODS nothing_known FOR TESTING.
    METHODS response_of_commit FOR TESTING.
ENDCLASS.
CLASS ltcl_response IMPLEMENTATION.
  METHOD error.
    result = NEW zcx_aib_message( text = text ).
  ENDMETHOD.
  METHOD assert.
    cl_abap_unit_assert=>assert_equals( act = zcl_aib_rap_response=>explain( failed = failed reported = reported )
                                        exp = exp ).
  ENDMETHOD.
  METHOD messages_of_all_entities.
    failed-order = VALUE #( ( %fail-cause = if_abap_behv=>cause-locked ) ).
    reported-order = VALUE #( ( number = '1' ) ( %msg = error( `Plant is missing` ) )
                              ( %msg = error( `Plant is missing` ) ) ).
    reported-item = VALUE #( ( %msg = error( `Quantity must be positive.` ) ) ).
    reported-%other = VALUE #( ( error( `Closed` ) ) ).
    assert( `Plant is missing. Quantity must be positive. Closed.` ).
  ENDMETHOD.
  METHOD error_before_information.
    reported-order = VALUE #(
      ( %msg = NEW zcx_aib_message( text = `Saved` severity = if_abap_behv_message=>severity-information ) )
      ( %msg = error( `Plant is missing` ) ) ).
    assert( `Plant is missing.` ).
  ENDMETHOD.
  METHOD cause_without_message.
    failed-item = VALUE #( ( %fail-cause = if_abap_behv=>cause-locked ) ).
    assert( `The object is locked by somebody else, try again later.` ).
  ENDMETHOD.
  METHOD nothing_known.
    failed-item = VALUE #( ( %fail-cause = if_abap_behv=>cause-unspecific ) ).
    assert( `The business object refused the change without a reason.` ).
  ENDMETHOD.
  METHOD response_of_commit.
    DATA dynamic_reported TYPE abp_behv_response_tab.
    DATA dynamic_failed TYPE abp_behv_response_tab.
    reported-order = VALUE #( ( %msg = error( `Plant is missing` ) ) ).
    dynamic_reported = VALUE #( ( root_name = 'ORDER' entity_name = 'ORDER' entries = REF #( reported-order ) ) ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_aib_rap_response=>explain( failed = dynamic_failed reported = dynamic_reported )
      exp = `Plant is missing.` ).
  ENDMETHOD.
ENDCLASS.
