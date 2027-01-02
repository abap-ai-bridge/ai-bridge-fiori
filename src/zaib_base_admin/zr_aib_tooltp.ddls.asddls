@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Tool'
@Metadata.ignorePropagatedAnnotations: true
define root view entity ZR_AIB_ToolTP
  as select from zaib_tool
  composition [0..*] of ZR_AIB_ToolFieldTP as _Field
  association [0..1] to ZR_AIB_ToolsetTP   as _Toolset on $projection.Toolset = _Toolset.Toolset
  association [0..1] to ZI_AIB_StatusVH    as _Status  on $projection.Status = _Status.Status
  association [0..1] to ZI_AIB_ToolKind    as _Kind    on $projection.ClassName = _Kind.ClassName
  association [0..1] to ZI_AIB_ConfirmationVH as _Confirmation on $projection.Confirmation = _Confirmation.Confirmation
  association [0..1] to ZI_AIB_ResultViewVH as _ResultView on $projection.ResultView = _ResultView.ResultView
  association [0..1] to ZI_AIB_RunModeVH as _RunMode on $projection.RunMode = _RunMode.RunMode
{
  key tool_name             as ToolName,
      toolset               as Toolset,
      class_name            as ClassName,
      source                as SourceView,
      status                as Status,
      max_rows              as MaxRows,
      confirmation          as Confirmation,
      result_view           as ResultView,
      run_mode              as RunMode,
      description           as Description,
      @Semantics.user.lastChangedBy: true
      last_changed_by       as LastChangedBy,
      // Only with this type the service shows a date and time and not a decimal number
      @Semantics.systemDateTime.lastChangedAt: true
      cast( last_changed_at as abp_lastchange_tstmpl preserving type ) as LastChangedAt,
      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      cast( local_last_changed_at as abp_locinst_lastchange_tstmpl preserving type ) as LocalLastChangedAt,
      // Only for custom entities: who confirmed which class for which entity
      query_class           as QueryClass,
      query_source          as QuerySource,
      confirmed_by          as ConfirmedBy,
      cast( confirmed_at as abp_lastchange_tstmpl preserving type ) as ConfirmedAt,
      _Field,
      _Toolset,
      _Status,
      _Kind,
      _Confirmation,
      _ResultView,
      _RunMode
}
