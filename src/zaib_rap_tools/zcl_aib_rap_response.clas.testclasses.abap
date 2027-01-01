"! Runs only in the system. Names such as %MSG cannot be declared, so the tests use the response types of a
"! business object of the maintenance app. Nothing of that object runs here.
CLASS ltcl_response DEFINITION FOR TESTING RISK LEVEL HARMLESS DURATION SHORT FINAL.
  PRIVATE SECTION.
    DATA failed TYPE RESPONSE FOR FAILED LATE zr_aib_accesstp.
    DATA reported TYPE RESPONSE FOR REPORTED LATE zr_aib_accesstp.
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
    failed-access = VALUE #( ( %fail-cause = if_abap_behv=>cause-locked ) ).
    reported-access = VALUE #( ( accessid = 'TEST' ) ( %msg = error( `Plant is missing` ) )
                              ( %msg = error( `Plant is missing` ) ) ).
    reported-assignedtool = VALUE #( ( %msg = error( `Quantity must be positive.` ) ) ).
    reported-%other = VALUE #( ( error( `Closed` ) ) ).
    assert( `Plant is missing. Quantity must be positive. Closed.` ).
  ENDMETHOD.
  METHOD error_before_information.
    reported-access = VALUE #(
      ( %msg = NEW zcx_aib_message( text = `Saved` severity = if_abap_behv_message=>severity-information ) )
      ( %msg = error( `Plant is missing` ) ) ).
    assert( `Plant is missing.` ).
  ENDMETHOD.
  METHOD cause_without_message.
    failed-assignedtool = VALUE #( ( %fail-cause = if_abap_behv=>cause-locked ) ).
    assert( `The object is locked by somebody else, try again later.` ).
  ENDMETHOD.
  METHOD nothing_known.
    failed-assignedtool = VALUE #( ( %fail-cause = if_abap_behv=>cause-unspecific ) ).
    assert( `The business object refused the change without a reason.` ).
  ENDMETHOD.
  METHOD response_of_commit.
    DATA dynamic_reported TYPE abp_behv_response_tab.
    DATA dynamic_failed TYPE abp_behv_response_tab.
    reported-access = VALUE #( ( %msg = error( `Plant is missing` ) ) ).
    dynamic_reported = VALUE #( ( root_name = 'ZR_AIB_ACCESSTP' entity_name = 'ZR_AIB_ACCESSTP'
                                  entries = REF #( reported-access ) ) ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_aib_rap_response=>explain( failed = dynamic_failed reported = dynamic_reported )
      exp = `Plant is missing.` ).
  ENDMETHOD.
ENDCLASS.
