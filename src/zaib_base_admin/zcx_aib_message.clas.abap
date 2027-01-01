"! Message of the maintenance apps with a free text of up to about 200 characters.
"! NEW_MESSAGE_WITH_TEXT of RAP cuts the text after 50 characters.
CLASS zcx_aib_message DEFINITION PUBLIC INHERITING FROM cx_no_check FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_abap_behv_message.
    METHODS constructor
      IMPORTING text     TYPE csequence
                severity TYPE if_abap_behv_message=>t_severity DEFAULT if_abap_behv_message=>severity-error.
  PRIVATE SECTION.
    CONSTANTS part_length TYPE i VALUE 50.
ENDCLASS.
CLASS zcx_aib_message IMPLEMENTATION.
  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    DATA parts TYPE string_table.
    DATA part TYPE string.
    super->constructor( ).
    if_abap_behv_message~m_severity = severity.
    " The message has four variables with 50 characters each. Splitting between words, because blanks at the
    " end of a variable get lost. The message text puts one blank between the variables.
    SPLIT text AT ` ` INTO TABLE DATA(words).
    LOOP AT words INTO DATA(word).
      IF part IS NOT INITIAL AND strlen( part ) + 1 + strlen( word ) > part_length.
        APPEND part TO parts.
        part = word.
      ELSEIF part IS INITIAL.
        part = word.
      ELSE.
        part = |{ part } { word }|.
      ENDIF.
    ENDLOOP.
    APPEND part TO parts.
    if_t100_dyn_msg~msgv1 = VALUE #( parts[ 1 ] OPTIONAL ).
    if_t100_dyn_msg~msgv2 = VALUE #( parts[ 2 ] OPTIONAL ).
    if_t100_dyn_msg~msgv3 = VALUE #( parts[ 3 ] OPTIONAL ).
    if_t100_dyn_msg~msgv4 = VALUE #( parts[ 4 ] OPTIONAL ).
    " Own message with only the four variables: the one of SAP brings a long text about batch input
    if_t100_message~t100key = VALUE #( msgid = 'ZAIB_ADMIN'
                                       msgno = '001'
                                       attr1 = 'IF_T100_DYN_MSG~MSGV1'
                                       attr2 = 'IF_T100_DYN_MSG~MSGV2'
                                       attr3 = 'IF_T100_DYN_MSG~MSGV3'
                                       attr4 = 'IF_T100_DYN_MSG~MSGV4' ).
  ENDMETHOD.
ENDCLASS.
