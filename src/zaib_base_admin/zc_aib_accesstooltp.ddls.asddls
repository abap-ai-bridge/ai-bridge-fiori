@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Tools of a Process'
@Metadata.allowExtensions: true
define view entity ZC_AIB_AccessToolTP
  as projection on ZR_AIB_AccessToolTP
{
  key AccessId,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ToolVH', element: 'ToolName' } }]
  key ToolName,
      IsEnabled,
      IsMandatory,
      _ToolText.Description as Description,
      _Access : redirected to parent ZC_AIB_AccessTP
}
