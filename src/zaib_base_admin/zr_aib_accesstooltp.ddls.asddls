@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Tool of a Process'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZR_AIB_AccessToolTP
  as select from zaib_acc_tool
  association to parent ZR_AIB_AccessTP as _Access on $projection.AccessId = _Access.AccessId
  association [0..1] to ZI_AIB_ToolVH as _ToolText on $projection.ToolName = _ToolText.ToolName
{
  key access_id as AccessId,
  key tool_name as ToolName,
      cast( enabled as abap_boolean preserving type )   as IsEnabled,
      cast( mandatory as abap_boolean preserving type ) as IsMandatory,
      _Access,
      _ToolText
}
