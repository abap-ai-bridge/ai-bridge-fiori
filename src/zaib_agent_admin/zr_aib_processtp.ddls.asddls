@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Process Settings'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_AIB_ProcessTP
  as select from zaib_process
  association [0..1] to ZI_AIB_ProcessVH as _Process on $projection.ProcessId = _Process.ProcessId
{
  key access_id             as ProcessId,
      model_alias           as ModelAlias,
      max_steps             as MaxSteps,
      max_tokens            as MaxTokens,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      // Only with this type the service shows a date and time and not a decimal number
      @Semantics.systemDateTime.lastChangedAt: true
      cast( last_changed_at as abp_lastchange_tstmpl preserving type ) as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      cast( local_last_changed_at as abp_locinst_lastchange_tstmpl preserving type ) as LocalLastChangedAt,
      _Process
}
