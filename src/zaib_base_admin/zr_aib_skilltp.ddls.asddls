@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Skill'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_AIB_SkillTP
  as select from zaib_skill
  association [0..1] to ZI_AIB_StatusVH as _Status on $projection.Status = _Status.Status
{
  key skill_name            as SkillName,
      toolset               as Toolset,
      status                as Status,
      description           as Description,
      body                  as SkillText,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      // Only with this type the service shows a date and time and not a decimal number
      @Semantics.systemDateTime.lastChangedAt: true
      cast( last_changed_at as abp_lastchange_tstmpl preserving type ) as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      cast( local_last_changed_at as abp_locinst_lastchange_tstmpl preserving type ) as LocalLastChangedAt,
      _Status
}
