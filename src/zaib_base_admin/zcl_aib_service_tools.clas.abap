"! Proposes reading tools for the entities of a service definition. Generates nothing and saves nothing:
"! the result is configuration for ZCL_AIB_TOOL_VIEW, or ZCL_AIB_TOOL_QUERY for a custom entity.
"! The tool reads the view and not the OData service.
CLASS zcl_aib_service_tools DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES:
      BEGIN OF ty_proposal,
        "! Name in the service
        entity      TYPE string,
        tool_name   TYPE zaib_tool-tool_name,
        source      TYPE zaib_tool-source,
        class_name  TYPE zaib_tool-class_name,
        description TYPE zaib_tool-description,
        fields      TYPE zcl_aib_tool_view=>tt_config,
        "! Why there can be no tool for it, otherwise initial
        problem     TYPE string,
        "! Why the tool cannot be released yet, otherwise initial
        warning     TYPE string,
      END OF ty_proposal,
      tt_proposal TYPE STANDARD TABLE OF ty_proposal WITH EMPTY KEY.
    "! @parameter service | service definition
    "! @parameter entity  | name in the service or name of the view, initial = all entities
    "! @parameter prefix  | start of the tool names
    METHODS propose
      IMPORTING service       TYPE csequence
                entity        TYPE csequence OPTIONAL
                prefix        TYPE csequence
      RETURNING VALUE(result) TYPE tt_proposal
      RAISING   zcx_aib_tool.
    "! SalesOrderItem -> sales_order_item
    METHODS tool_name
      IMPORTING prefix        TYPE csequence
                entity        TYPE csequence
      RETURNING VALUE(result) TYPE string.
    "! SalesOrder -> salesOrder. A name without upper and lower case becomes lower case.
    METHODS json_name
      IMPORTING name          TYPE csequence
      RETURNING VALUE(result) TYPE string.
    METHODS constructor.
    "! TravelID -> Travel ID. Initial if the name has no upper and lower case, so its words are unknown.
    METHODS words
      IMPORTING name          TYPE csequence
      RETURNING VALUE(result) TYPE string.
  PRIVATE SECTION.
    DATA reader TYPE REF TO zcl_aib_service_reader.
    CONSTANTS max_name_length TYPE i VALUE 40.
    METHODS propose_tool
      IMPORTING view          TYPE csequence
                entity        TYPE csequence
                prefix        TYPE csequence
      RETURNING VALUE(result) TYPE ty_proposal.
    "! Initial if a tool can read the entity
    METHODS why_not
      IMPORTING view          TYPE csequence
      RETURNING VALUE(result) TYPE string.
    "! Key fields become filters: the first one is mandatory, so an item tool finds all items of a document
    METHODS propose_fields
      IMPORTING view          TYPE csequence
      RETURNING VALUE(result) TYPE zcl_aib_tool_view=>tt_config
      RAISING   zcx_aib_tool.
    METHODS label
      IMPORTING target        TYPE REF TO if_xco_cds_ann_target
      RETURNING VALUE(result) TYPE string.
ENDCLASS.
CLASS zcl_aib_service_tools IMPLEMENTATION.
  METHOD constructor.
    reader = zcl_aib_service_reader=>get( ).
  ENDMETHOD.

  METHOD propose.
    DATA(definition) = reader->service_definition( to_upper( condense( service ) ) ).
    IF service IS INITIAL OR definition->exists( ) = abap_false.
      RAISE EXCEPTION NEW zcx_aib_tool( message = |Service definition { service } not found. |
        && `Without ai-bridge-fiori-onprem only objects of software components for ABAP Cloud are visible.` ).
    ENDIF.
    DATA(wanted) = to_upper( condense( entity ) ).
    LOOP AT definition->exposures->all->get( ) INTO DATA(exposure).
      DATA(view) = to_upper( exposure->cds_entity ).
      DATA(name) = CONV string( exposure->content( )->get_alias( ) ).
      IF name IS INITIAL.
        name = exposure->cds_entity.
      ENDIF.
      IF wanted IS INITIAL OR wanted = to_upper( name ) OR wanted = view.
        APPEND propose_tool( view = view entity = name prefix = prefix ) TO result.
      ENDIF.
    ENDLOOP.
    IF result IS INITIAL.
      RAISE EXCEPTION NEW zcx_aib_tool( message = |Service definition { service } has no entity { entity }.| ).
    ENDIF.
  ENDMETHOD.

  METHOD tool_name.
    result = replace( val = |{ prefix }_{ entity }| pcre = `([a-z0-9])([A-Z])` with = `$1_$2` occ = 0 ).
    result = replace( val = to_lower( result ) pcre = `[^a-z0-9]+` with = `_` occ = 0 ).
    result = replace( val = result pcre = `^_|_$` with = `` occ = 0 ).
  ENDMETHOD.

  METHOD json_name.
    result = COND #( WHEN name = to_upper( name ) THEN to_lower( name )
                     ELSE to_lower( substring( val = name len = 1 ) ) && substring( val = name off = 1 ) ).
  ENDMETHOD.

  METHOD words.
    IF name = to_upper( name ).
      RETURN.
    ENDIF.
    result = replace( val = name pcre = `([a-z0-9])([A-Z])` with = `$1 $2` occ = 0 ).
    result = replace( val = result pcre = `([A-Z])([A-Z][a-z])` with = `$1 $2` occ = 0 ).
    result = replace( val = result sub = `_` with = ` ` occ = 0 ).
  ENDMETHOD.

  METHOD propose_tool.
    result-entity = entity.
    result-source = view.
    DATA(name) = tool_name( prefix = prefix entity = entity ).
    result-tool_name = name.
    result-problem = COND #( WHEN strlen( name ) > max_name_length
                             THEN |tool name longer than { max_name_length } characters, use a shorter prefix|
                             ELSE why_not( view ) ).
    IF result-problem IS NOT INITIAL.
      RETURN.
    ENDIF.
    TRY.
        result-fields = propose_fields( view ).
      CATCH zcx_aib_tool INTO DATA(error).
        result-problem = error->get_text( ).
        RETURN.
    ENDTRY.
    IF result-fields IS INITIAL.
      result-problem = `no field with a supported type`.
      RETURN.
    ENDIF.
    DATA(query_class) = reader->query_class( view ).
    IF query_class IS NOT INITIAL.
      result-class_name = zcl_aib_tool_query=>class_name.
      result-warning = |confirm the query class { query_class } first|.
    ELSEIF zcl_aib_admin=>is_protected( result-source ) = abap_false.
      " A draft is still useful: a person can replace the view by an own one with an access control
      result-warning = `no access control with #MANDATORY`.
    ENDIF.
    " Only a start: the AI chooses the tool by this text, so a person should improve it
    " Not the label of the view: it comes in the logon language and would give a mixed sentence.
    DATA(title) = words( entity ).
    result-description = |Reads { COND string( WHEN title IS INITIAL THEN entity ELSE title ) }|.
    READ TABLE result-fields INTO DATA(filter) WITH KEY role = 'R'.
    IF sy-subrc = 0.
      result-description = |{ result-description } by { filter-json_name }|.
    ENDIF.
  ENDMETHOD.

  METHOD why_not.
    DATA(type) = reader->entity( view )->get_data_definition( )->get_type( )->value.
    CASE type.
      WHEN xco_cp_data_definition=>type->custom_entity->value.
        IF reader->custom_entity( view )->parameters->all->get( ) IS NOT INITIAL.
          result = `custom entity with parameters, not supported`.
        ELSEIF reader->query_class( view ) IS INITIAL.
          result = `custom entity without a query class`.
        ENDIF.
      WHEN xco_cp_data_definition=>type->view_entity->value.
        DATA(parameters) = reader->view_entity( view )->parameters->all->get( ).
      WHEN xco_cp_data_definition=>type->view->value.
        parameters = reader->view( view )->parameters->all->get( ).
      WHEN xco_cp_data_definition=>type->projection_view->value.
        CLEAR parameters.
      WHEN OTHERS.
        result = `not a view`.
    ENDCASE.
    IF result IS INITIAL AND parameters IS NOT INITIAL.
      result = `view with parameters, not supported`.
    ENDIF.
  ENDMETHOD.

  METHOD propose_fields.
    DATA type_descr TYPE REF TO cl_abap_typedescr.
    DATA element TYPE REF TO cl_abap_elemdescr.
    result = NEW zcl_aib_tool_view( )->propose_fields( CONV #( view ) ).
    cl_abap_typedescr=>describe_by_name( EXPORTING  p_name         = view
                                         RECEIVING  p_descr_ref    = type_descr
                                         EXCEPTIONS type_not_found = 1 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION NEW zcx_aib_tool( message = |View { view } not found.| ).
    ENDIF.
    DATA(components) = CAST cl_abap_structdescr( type_descr )->get_components( ).
    DATA(role) = `R`.
    LOOP AT reader->entity( view )->fields->all->get( ) INTO DATA(field).
      DATA(field_name) = to_upper( field->name ).
      READ TABLE result ASSIGNING FIELD-SYMBOL(<proposal>) WITH KEY field_name = field_name.
      IF sy-subrc <> 0.
        CONTINUE. " association or type that the tool cannot return
      ENDIF.
      DATA(content) = field->content( ).
      IF content->get_virtual_indicator( ) = abap_true.
        " Only the service calculates it, the view returns an initial value
        DELETE result WHERE field_name = field_name.
        CONTINUE.
      ENDIF.
      " The structure only knows upper case, the source of the view also has the words
      DATA(source_name) = CONV string( content->get_alias( ) ).
      IF source_name IS INITIAL.
        source_name = content->get_original_name( ).
      ENDIF.
      IF to_upper( source_name ) = field_name.
        <proposal>-json_name = json_name( source_name ).
      ENDIF.
      <proposal>-text = label( field ).
      IF <proposal>-text IS INITIAL.
        " There is no label in the logon language
        <proposal>-text = words( source_name ).
      ENDIF.
      element ?= components[ name = field_name ]-type.
      <proposal>-is_alpha = xsdbool( element->edit_mask = '==ALPHA' ).
      IF content->get_key_indicator( ) = abap_true
          AND element->type_kind <> cl_abap_typedescr=>typekind_packed
          AND element->type_kind <> cl_abap_typedescr=>typekind_int.
        <proposal>-role = role.
        role = `O`.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD label.
    TRY.
        DATA(annotation) = reader->annotations( target )->pick( 'ENDUSERTEXT.LABEL' ).
        IF annotation IS BOUND.
          annotation->get_value( )->write_to( REF #( result ) ).
        ENDIF.
      CATCH cx_root.
        " A missing label must not stop the wizard
        CLEAR result.
    ENDTRY.
    IF result CO ` 0`.
      CLEAR result. " XCO returns 0 for some fields without a label
    ENDIF.
  ENDMETHOD.
ENDCLASS.
