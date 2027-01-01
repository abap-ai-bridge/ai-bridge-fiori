@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Access Point'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_AIB_AccessTP
  as select from zaib_access
  composition [0..*] of ZR_AIB_AccessToolsetTP as _Toolset
  composition [0..*] of ZR_AIB_AccessToolTP    as _Tool
  association [0..1] to ZI_AIB_AccessKindVH as _Kind   on $projection.Kind = _Kind.Kind
  association [0..1] to ZI_AIB_LogLevelVH as _LogEdge on $projection.LogEdge = _LogEdge.LogLevel
  association [0..1] to ZI_AIB_LogLevelVH as _LogSap on $projection.LogSap = _LogSap.LogLevel
  association [0..1] to ZI_AIB_StatusVH     as _Status on $projection.Status = _Status.Status
{
  key access_id             as AccessId,
      kind                  as Kind,
      status                as Status,
      langu                 as Language,
      calls_per_min         as CallsPerMin,
      cast( may_write as abap_boolean preserving type ) as MayWrite,
      responsible           as Responsible,
      description           as Description,
      instructions          as Instructions,
      log_sap               as LogSap,
      log_edge              as LogEdge,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      // Only with this type the service shows a date and time and not a decimal number
      @Semantics.systemDateTime.lastChangedAt: true
      cast( last_changed_at as abp_lastchange_tstmpl preserving type ) as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      cast( local_last_changed_at as abp_locinst_lastchange_tstmpl preserving type ) as LocalLastChangedAt,
      _Toolset,
      _Tool,
      _Kind,
      _LogEdge,
      _LogSap,
      _Status
}
