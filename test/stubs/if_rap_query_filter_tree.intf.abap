"! Only for abaplint, never installed: signatures of a released SAP interface, types are simplified
INTERFACE if_rap_query_filter_tree PUBLIC.
  METHODS get_root_node
    RETURNING VALUE(ro_node) TYPE REF TO object.
ENDINTERFACE.
