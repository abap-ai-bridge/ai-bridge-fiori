"! Access to service definitions and views for the wizard, with the XCO library that is released for ABAP Cloud.
"! It does not see all objects: in our test neither those of the software component HOME nor those of SAP.
"! ZCL_AIB_SERVICE_READER_OP in ai-bridge-fiori-onprem replaces the calls with those of Standard ABAP, which see all.
CLASS zcl_aib_service_reader DEFINITION PUBLIC CREATE PUBLIC.
  PUBLIC SECTION.
    "! The reader of ai-bridge-fiori-onprem if it is installed, otherwise this one
    CLASS-METHODS get
      RETURNING VALUE(result) TYPE REF TO zcl_aib_service_reader.
    METHODS service_definition
      IMPORTING name          TYPE csequence
      RETURNING VALUE(result) TYPE REF TO if_xco_service_definition.
    METHODS entity
      IMPORTING name          TYPE csequence
      RETURNING VALUE(result) TYPE REF TO if_xco_cds_entity.
    METHODS view
      IMPORTING name          TYPE csequence
      RETURNING VALUE(result) TYPE REF TO if_xco_cds_view.
    METHODS view_entity
      IMPORTING name          TYPE csequence
      RETURNING VALUE(result) TYPE REF TO if_xco_cds_view_entity.
    "! Own, inherited and derived annotations together
    METHODS annotations
      IMPORTING target        TYPE REF TO if_xco_cds_ann_target
      RETURNING VALUE(result) TYPE REF TO if_xco_cds_annotations.
  PRIVATE SECTION.
    CONSTANTS reader_onprem TYPE c LENGTH 30 VALUE 'ZCL_AIB_SERVICE_READER_OP'.
ENDCLASS.
CLASS zcl_aib_service_reader IMPLEMENTATION.
  METHOD get.
    TRY.
        CREATE OBJECT result TYPE (reader_onprem).
      CATCH cx_sy_create_object_error.
        result = NEW #( ).
    ENDTRY.
  ENDMETHOD.

  METHOD service_definition.
    result = xco_cp_abap_repository=>object->srvd->for( CONV #( name ) ).
  ENDMETHOD.

  METHOD entity.
    result = xco_cp_cds=>entity( CONV #( name ) ).
  ENDMETHOD.

  METHOD view.
    result = xco_cp_cds=>view( CONV #( name ) ).
  ENDMETHOD.

  METHOD view_entity.
    result = xco_cp_cds=>view_entity( CONV #( name ) ).
  ENDMETHOD.

  METHOD annotations.
    result = xco_cp_cds=>annotations->aggregated->of( target ).
  ENDMETHOD.
ENDCLASS.
