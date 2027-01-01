"! Customizing requests for the tables of the maintenance app
INTERFACE zif_aib_transport PUBLIC.
  TYPES ty_table TYPE c LENGTH 30.
  "! Is the client open for changes of this table?
  METHODS is_editable
    IMPORTING table         TYPE ty_table
    RETURNING VALUE(result) TYPE abap_bool.
  "! Abap_false if the client settings do not allow any transport, then RECORD must not be called
  METHODS is_allowed
    IMPORTING table         TYPE ty_table
    RETURNING VALUE(result) TYPE abap_bool.
  "! Writes the keys of the rows into a request and returns its number. Deleted rows are recorded in the
  "! same way. Takes the newest open customizing request of the user whose
  "! description starts with AI Bridge, and raises an exception if there is none.
  "! Commits the database, so call it before anything is written. RAP only allows that with STRICT,
  "! with STRICT ( 2 ) it ends in a dump.
  METHODS record
    IMPORTING table         TYPE ty_table
              rows          TYPE STANDARD TABLE
    RETURNING VALUE(result) TYPE string
    RAISING   zcx_aib_tool.
ENDINTERFACE.
