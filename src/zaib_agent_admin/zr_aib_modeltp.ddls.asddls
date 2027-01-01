@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Model'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_AIB_ModelTP
  as select from zaib_llm_model
{
  key model_alias           as ModelAlias,
      conn_id               as ConnectionId,
      model_id              as ModelId,
      max_output            as MaxOutput,
      effort                as Effort,
      description           as Description,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      // Only with this type the service shows a date and time and not a decimal number
      @Semantics.systemDateTime.lastChangedAt: true
      cast( last_changed_at as abp_lastchange_tstmpl preserving type ) as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      cast( local_last_changed_at as abp_locinst_lastchange_tstmpl preserving type ) as LocalLastChangedAt
}
