@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Toolset of an Access Point'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZR_AIB_AccessToolsetTP
  as select from zaib_acc_toolset
  association to parent ZR_AIB_AccessTP as _Access on $projection.AccessId = _Access.AccessId
  association [0..1] to ZI_AIB_ToolsetVH as _ToolsetText on $projection.Toolset = _ToolsetText.Toolset
{
  key access_id as AccessId,
  key toolset   as Toolset,
      _Access,
      _ToolsetText
}
