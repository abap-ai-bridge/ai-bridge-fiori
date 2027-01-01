@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Model'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_AIB_ModelTP
  provider contract transactional_query
  as projection on ZR_AIB_ModelTP
{
      @Search.defaultSearchElement: true
  key ModelAlias,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ConnectionVH', element: 'ConnectionId' } }]
      ConnectionId,
      ModelId,
      MaxOutput,
      Effort,
      @Search.defaultSearchElement: true
      Description,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
