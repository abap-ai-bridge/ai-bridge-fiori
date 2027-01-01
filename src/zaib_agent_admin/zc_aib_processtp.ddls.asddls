@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Process Settings'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_AIB_ProcessTP
  provider contract transactional_query
  as projection on ZR_AIB_ProcessTP
{
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ProcessVH', element: 'ProcessId' } }]
      @Search.defaultSearchElement: true
  key ProcessId,
      _Process.Description as Description,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ModelVH', element: 'ModelAlias' } }]
      ModelAlias,
      MaxSteps,
      MaxTokens,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
