@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Lock'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_AIB_LockTP
  as select from zaib_lock
  association [0..1] to ZI_AIB_LockKindVH as _Kind on $projection.ObjectKind = _Kind.ObjectKind
{
  key object_kind          as ObjectKind,
  key object_name          as ObjectName,
      // PFCG stores values in upper case, tool names are lower case
      upper( object_name ) as ObjectNameUpper,
      reason               as Reason,
      @Semantics.user.createdBy: true
      locked_by            as LockedBy,
      // Only with this type the service shows a date and time and not a decimal number
      @Semantics.systemDateTime.createdAt: true
      cast( locked_at as abp_creation_tstmpl preserving type ) as LockedAt,
      _Kind
}
