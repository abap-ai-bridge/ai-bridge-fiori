"! Only for abaplint, never installed: signatures of a released SAP interface, types are simplified
INTERFACE if_rap_query_aggregation PUBLIC.
  METHODS get_aggregated_elements
    RETURNING VALUE(rt_aggregated_elements) TYPE string_table.
  METHODS get_grouped_elements
    RETURNING VALUE(rt_grouped_elements) TYPE string_table.
ENDINTERFACE.
