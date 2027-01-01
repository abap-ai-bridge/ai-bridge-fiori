CLASS lhc_lock DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested FOR objectlock RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested FOR objectlock RESULT result.
    METHODS set_lock FOR MODIFY IMPORTING keys FOR ACTION objectlock~setlock RESULT result.
    METHODS remove_lock FOR MODIFY IMPORTING keys FOR ACTION objectlock~removelock.
    METHODS check
      IMPORTING lock TYPE zaib_lock
      RAISING   zcx_aib_tool.
ENDCLASS.
CLASS lhc_lock IMPLEMENTATION.
  METHOD get_global_authorizations.
    result = VALUE #(
      %action-setlock    = COND #( WHEN zcl_aib_admin=>may_lock( ) = abap_true
                                   THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized )
      %action-removelock = COND #( WHEN zcl_aib_admin=>may_lock( unlock = abap_true ) = abap_true
                                   THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ) ).
  ENDMETHOD.

  METHOD get_instance_authorizations.
    LOOP AT keys INTO DATA(key).
      APPEND VALUE #(
        %tky               = key-%tky
        %action-removelock = COND #( WHEN zcl_aib_admin=>may_lock( unlock = abap_true
                                                                   kind   = key-objectkind
                                                                   name   = key-objectname ) = abap_true
                                     THEN if_abap_behv=>auth-allowed ELSE if_abap_behv=>auth-unauthorized ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_lock.
    LOOP AT keys INTO DATA(key).
      DATA(lock) = VALUE zaib_lock( object_kind = to_upper( key-%param-objectkind ) reason = key-%param-reason ).
      " A lock only works with the exact name: tools are lower case, everything else is upper case
      lock-object_name = COND #( WHEN lock-object_kind = zif_aib_catalog=>lock_kind-tool
                                 THEN to_lower( condense( key-%param-objectname ) )
                                 ELSE to_upper( condense( key-%param-objectname ) ) ).
      TRY.
          check( lock ).
        CATCH zcx_aib_tool INTO DATA(error).
          APPEND VALUE #( %cid = key-%cid ) TO failed-objectlock.
          APPEND VALUE #( %cid = key-%cid %msg = NEW zcx_aib_message( text = error->get_text( ) ) )
            TO reported-objectlock.
          CONTINUE.
      ENDTRY.
      MODIFY ENTITIES OF zr_aib_locktp IN LOCAL MODE
        ENTITY objectlock CREATE FIELDS ( objectkind objectname reason )
        WITH VALUE #( ( %cid       = key-%cid
                        objectkind = lock-object_kind
                        objectname = lock-object_name
                        reason     = lock-reason ) )
        FAILED DATA(create_failed) REPORTED DATA(create_reported).
      APPEND LINES OF create_failed-objectlock TO failed-objectlock.
      APPEND LINES OF create_reported-objectlock TO reported-objectlock.
      READ ENTITIES OF zr_aib_locktp IN LOCAL MODE
        ENTITY objectlock ALL FIELDS
        WITH VALUE #( ( objectkind = lock-object_kind objectname = lock-object_name ) ) RESULT DATA(rows).
      result = VALUE #( BASE result FOR row IN rows ( %cid = key-%cid %param = row ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD remove_lock.
    MODIFY ENTITIES OF zr_aib_locktp IN LOCAL MODE
      ENTITY objectlock DELETE FROM VALUE #( FOR key IN keys ( %tky = key-%tky ) )
      FAILED DATA(delete_failed) REPORTED DATA(delete_reported).
    APPEND LINES OF delete_failed-objectlock TO failed-objectlock.
    APPEND LINES OF delete_reported-objectlock TO reported-objectlock.
  ENDMETHOD.

  METHOD check.
    IF lock-object_name IS INITIAL OR lock-reason IS INITIAL.
      RAISE EXCEPTION NEW zcx_aib_tool( message = `Name and reason are mandatory.` ).
    ENDIF.
    IF zcl_aib_admin=>may_lock( kind = lock-object_kind name = lock-object_name ) = abap_false.
      RAISE EXCEPTION NEW zcx_aib_tool( message = |You may not lock { lock-object_name }.| ).
    ENDIF.
    CASE lock-object_kind.
      WHEN zif_aib_catalog=>lock_kind-access.
        SELECT SINGLE FROM zaib_access FIELDS @abap_true WHERE access_id = @lock-object_name INTO @DATA(is_known).
      WHEN zif_aib_catalog=>lock_kind-toolset.
        SELECT SINGLE FROM zaib_toolset FIELDS @abap_true WHERE toolset = @lock-object_name INTO @is_known.
      WHEN zif_aib_catalog=>lock_kind-tool.
        SELECT SINGLE FROM zaib_tool FIELDS @abap_true WHERE tool_name = @lock-object_name INTO @is_known.
      WHEN OTHERS.
        RAISE EXCEPTION NEW zcx_aib_tool( message = `Kind: A access point, S toolset or T tool.` ).
    ENDCASE.
    IF is_known = abap_false.
      RAISE EXCEPTION NEW zcx_aib_tool( message = |{ lock-object_name } does not exist, nothing was locked.| ).
    ENDIF.
    SELECT SINGLE FROM zaib_lock FIELDS @abap_true
      WHERE object_kind = @lock-object_kind AND object_name = @lock-object_name INTO @DATA(is_locked).
    IF is_locked = abap_true.
      RAISE EXCEPTION NEW zcx_aib_tool( message = |{ lock-object_name } is already locked.| ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
