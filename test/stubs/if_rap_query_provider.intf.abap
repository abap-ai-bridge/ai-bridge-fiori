"! Only for abaplint, never installed: signatures of a released SAP interface, types are simplified
INTERFACE if_rap_query_provider PUBLIC.
  METHODS select
    IMPORTING io_request TYPE REF TO if_rap_query_request io_response TYPE REF TO if_rap_query_response
    RAISING cx_rap_query_prov_not_impl cx_rap_query_provider.
ENDINTERFACE.
