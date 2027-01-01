@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Toolsets of an Access Point'
@Metadata.allowExtensions: true
define view entity ZC_AIB_AccessToolsetTP
  as projection on ZR_AIB_AccessToolsetTP
{
  key AccessId,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ToolsetVH', element: 'Toolset' } }]
  key Toolset,
      _ToolsetText.Description as Description,
      _Access : redirected to parent ZC_AIB_AccessTP
}
