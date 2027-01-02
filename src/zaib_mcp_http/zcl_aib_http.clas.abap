"! HTTP entry point for ABAP Cloud. Handler class of the HTTP service ZAIB_MCP.
"! Address: .../zaib_mcp/<access point>, e.g. .../zaib_mcp/demo
"! .../zaib_mcp/<access point>/approve/<question> is the page on which a person approves a change.
CLASS zcl_aib_http DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_http_service_extension.
    "! Also for the calls that it starts in the background
    CLASS-METHODS create_invoker
      RETURNING VALUE(result) TYPE REF TO zif_aib_invoker.
  PRIVATE SECTION.
    METHODS read_request
      IMPORTING request       TYPE REF TO if_web_http_request
      RETURNING VALUE(result) TYPE zcl_aib_mcp_protocol=>ty_request
      RAISING   cx_web_message_error.
    METHODS approval_page
      IMPORTING request       TYPE REF TO if_web_http_request
                response      TYPE REF TO if_web_http_response
                question_id   TYPE string
      RAISING   cx_web_message_error.
    METHODS access_id
      IMPORTING request       TYPE REF TO if_web_http_request
      RETURNING VALUE(result) TYPE string
      RAISING   cx_web_message_error.
    METHODS decode_name
      IMPORTING name          TYPE string
      RETURNING VALUE(result) TYPE string.
ENDCLASS.
CLASS zcl_aib_http IMPLEMENTATION.
  METHOD if_http_service_extension~handle_request.
    TRY.
        DATA(question_id) = zcl_aib_approval_page=>question_id( request->get_header_field( `~path_info` ) ).
        IF question_id IS NOT INITIAL.
          approval_page( request = request response = response question_id = question_id ).
          RETURN.
        ENDIF.
        DATA(mcp_request) = read_request( request ).
        DATA(adapter) = NEW zcl_aib_mcp_adapter( invoker   = create_invoker( )
                                                 access_id = access_id( request ) ).
        DATA(mcp_response) = NEW zcl_aib_mcp_protocol( adapter )->handle( mcp_request ).
      CATCH cx_root.
        mcp_response = VALUE #( status = 500 ). " do not expose error texts
    ENDTRY.
    TRY.
        response->set_status( mcp_response-status ).
        response->set_header_field( i_name = `Cache-Control` i_value = `no-store` ).
        IF mcp_response-status = 405.
          response->set_header_field( i_name = `Allow` i_value = `POST` ).
        ENDIF.
        IF mcp_response-body IS NOT INITIAL.
          response->set_header_field( i_name = `Content-Type` i_value = `application/json; charset=utf-8` ).
          response->set_text( mcp_response-body ).
        ENDIF.
      CATCH cx_web_message_error.
        RETURN.
    ENDTRY.
  ENDMETHOD.

  METHOD create_invoker.
    result = NEW zcl_aib_invoker( catalog    = NEW zcl_aib_catalog( )
                                  authorizer = NEW zcl_aib_authorizer( )
                                  factory    = NEW zcl_aib_factory( )
                                  limiter    = NEW zcl_aib_limiter( )
                                  audit      = NEW zcl_aib_audit( )
                                  tx         = NEW zcl_aib_rap_tx( )
                                  starter    = NEW zcl_aib_task_starter( ) ).
  ENDMETHOD.

  METHOD approval_page.
    DATA(page) = NEW zcl_aib_approval_page( NEW zcl_aib_rap_tx( ) )->handle(
      question_id = question_id
      request     = VALUE #( http_method   = request->get_method( )
                             origin        = request->get_header_field( `origin` )
                             host          = request->get_header_field( `host` )
                             authorization = request->get_header_field( `authorization` )
                             body          = request->get_binary( ) ) ).
    response->set_status( page-status ).
    LOOP AT page-headers INTO DATA(header).
      response->set_header_field( i_name = header-name i_value = header-value ).
    ENDLOOP.
    response->set_text( page-html ).
  ENDMETHOD.

  METHOD read_request.
    result = VALUE #( http_method  = request->get_method( )
                      origin       = request->get_header_field( `origin` )
                      host         = request->get_header_field( `host` )
                      path         = request->get_header_field( `~path` )
                      content_type = request->get_header_field( `content-type` )
                      version      = request->get_header_field( `mcp-protocol-version` )
                      mcp_method   = request->get_header_field( `mcp-method` )
                      mcp_name     = decode_name( request->get_header_field( `mcp-name` ) )
                      body         = request->get_binary( ) ).
  ENDMETHOD.

  METHOD access_id.
    " Path after the service node
    DATA(path) = request->get_header_field( `~path_info` ).
    SPLIT path AT `/` INTO TABLE DATA(parts).
    DELETE parts WHERE table_line IS INITIAL.
    IF lines( parts ) = 1.
      result = parts[ 1 ].
    ENDIF.
  ENDMETHOD.

  METHOD decode_name.
    result = name.
    IF name CP `=?base64?*?=`.
      DATA(length) = strlen( name ) - 11.
      TRY.
          result = cl_web_http_utility=>decode_base64( substring( val = name off = 9 len = length ) ).
        CATCH cx_root.
          CLEAR result. " leads to HeaderMismatch
      ENDTRY.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
