@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Field of a Tool'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZR_AIB_ToolFieldTP
  as select from zaib_tool_field
  association to parent ZR_AIB_ToolTP as _Tool on $projection.ToolName = _Tool.ToolName
  association [0..1] to ZI_AIB_FieldRoleVH  as _FieldRole  on $projection.FieldRole = _FieldRole.FieldRole
  association [0..1] to ZI_AIB_FilterKindVH as _FilterKind on $projection.FilterKind = _FilterKind.FilterKind
  association [0..1] to ZI_AIB_ProtectionVH as _Protection on $projection.Protection = _Protection.Protection
{
  key tool_name   as ToolName,
  key field_name  as FieldName,
      pos         as FieldPosition,
      json_name   as JsonName,
      role        as FieldRole,
      cast( is_alpha as abap_boolean preserving type ) as IsAlpha,
      filter_kind as FilterKind,
      text        as FieldText,
      protection  as Protection,
      protection_type as ProtectionType,
      _Tool,
      _FieldRole,
      _FilterKind,
      _Protection
}
