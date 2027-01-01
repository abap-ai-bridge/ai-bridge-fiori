"! Access to service definitions and views for the wizard, with the XCO library that is released for ABAP Cloud.
"! It does not see all objects: in our test neither those of the software component HOME nor those of SAP.
"! ZCL_AIB_SERVICE_READER_OP in ai-bridge-fiori-onprem replaces the calls with those of Standard ABAP, which see all.
CLASS zcl_aib_service_reader DEFINITION PUBLIC CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_name,
        name        TYPE zaib_tool-source,
        description TYPE c LENGTH 60,
      END OF ty_name,
      tt_name       TYPE STANDARD TABLE OF ty_name WITH EMPTY KEY,
      tt_name_range TYPE RANGE OF zaib_tool-source.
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
    METHODS custom_entity
      IMPORTING name          TYPE csequence
      RETURNING VALUE(result) TYPE REF TO if_xco_cds_custom_entity.
    "! Class behind a custom entity. Initial if it is none, or if this reader does not see it.
    METHODS query_class
      IMPORTING entity        TYPE csequence
      RETURNING VALUE(result) TYPE zaib_tool-query_class.
    "! Names of CDS views, or of custom entities
    METHODS entity_names
      IMPORTING custom_entities TYPE abap_bool
                names           TYPE tt_name_range
                max_rows        TYPE i
      RETURNING VALUE(result)   TYPE tt_name.
    "! Source code with the local classes of a global class. Not readable in ABAP Cloud, so this reader returns only a comment.
    METHODS local_source
      IMPORTING class_name    TYPE csequence
      RETURNING VALUE(result) TYPE string.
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

  METHOD custom_entity.
    result = xco_cp_cds=>custom_entity( CONV #( name ) ).
  ENDMETHOD.

  METHOD query_class.
    DATA value TYPE string.
    TRY.
        DATA(annotation) = annotations( entity( to_upper( entity ) ) )->pick( 'OBJECTMODEL.QUERY.IMPLEMENTEDBY' ).
        IF annotation IS BOUND.
          annotation->get_value( )->write_to( REF #( value ) ).
        ENDIF.
      CATCH cx_root.
        " Not a CDS entity
        RETURN.
    ENDTRY.
    " 'ABAP:ZCL_MY_QUERY'
    value = to_upper( condense( value ) ).
    IF value CP `ABAP:*`.
      result = substring_after( val = value sub = `:` ).
    ENDIF.
  ENDMETHOD.

  METHOD entity_names.
    LOOP AT xco_cp_abap_repository=>objects->ddls->all->in( xco_cp_abap=>repository )->get( ) INTO DATA(definition).
      DATA(name) = CONV zaib_tool-source( to_upper( definition->name ) ).
      IF name NOT IN names.
        CONTINUE.
      ENDIF.
      DATA(type) = definition->get_type( )->value.
      DATA(is_custom) = xsdbool( type = xco_cp_data_definition=>type->custom_entity->value ).
      DATA(is_view) = xsdbool( type = xco_cp_data_definition=>type->view_entity->value
                            OR type = xco_cp_data_definition=>type->projection_view->value
                            OR type = xco_cp_data_definition=>type->view->value ).
      IF custom_entities = abap_true AND is_custom = abap_true OR custom_entities = abap_false AND is_view = abap_true.
        APPEND VALUE #( name = name ) TO result.
      ENDIF.
      IF lines( result ) >= max_rows.
        EXIT.
      ENDIF.
    ENDLOOP.
    SORT result BY name.
  ENDMETHOD.

  METHOD local_source.
    result = |* { class_name }: not readable in ABAP Cloud|.
  ENDMETHOD.

  METHOD annotations.
    result = xco_cp_cds=>annotations->aggregated->of( target ).
  ENDMETHOD.
ENDCLASS.
