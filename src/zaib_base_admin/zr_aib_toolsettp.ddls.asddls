@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Toolset'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_AIB_ToolsetTP
  as select from zaib_toolset
  association [0..1] to ZI_AIB_LogLevelVH as _LogEdge on $projection.LogEdge = _LogEdge.LogLevel
  association [0..1] to ZI_AIB_LogLevelVH as _LogSap on $projection.LogSap = _LogSap.LogLevel
  association [0..1] to ZI_AIB_StatusVH as _Status on $projection.Status = _Status.Status
{
  key toolset               as Toolset,
      status                as Status,
      responsible           as Responsible,
      description           as Description,
      log_sap               as LogSap,
      log_edge              as LogEdge,
      cast( is_protected as abap_boolean preserving type ) as IsProtected,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      // Only with this type the service shows a date and time and not a decimal number
      @Semantics.systemDateTime.lastChangedAt: true
      cast( last_changed_at as abp_lastchange_tstmpl preserving type ) as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      cast( local_last_changed_at as abp_locinst_lastchange_tstmpl preserving type ) as LocalLastChangedAt,
      _LogEdge,
      _LogSap,
      _Status
}
