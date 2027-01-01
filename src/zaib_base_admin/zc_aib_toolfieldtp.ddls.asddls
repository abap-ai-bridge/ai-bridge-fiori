@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Fields of a Tool'
@Metadata.allowExtensions: true
define view entity ZC_AIB_ToolFieldTP
  as projection on ZR_AIB_ToolFieldTP
{
  key ToolName,
  key FieldName,
      FieldPosition,
      JsonName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_FieldRoleVH', element: 'FieldRole' } }]
      @ObjectModel.text.element: ['FieldRoleName']
      FieldRole,
      _FieldRole.FieldRoleName   as FieldRoleName,
      IsAlpha,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_FilterKindVH', element: 'FilterKind' } }]
      @ObjectModel.text.element: ['FilterKindName']
      FilterKind,
      _FilterKind.FilterKindName as FilterKindName,
      FieldText,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ProtectionVH', element: 'Protection' } }]
      @ObjectModel.text.element: ['ProtectionName']
      Protection,
      _Protection.ProtectionName as ProtectionName,
      ProtectionType,
      _Tool : redirected to parent ZC_AIB_ToolTP
}
