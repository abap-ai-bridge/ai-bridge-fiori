@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Toolsets'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_AIB_ToolsetTP
  provider contract transactional_query
  as projection on ZR_AIB_ToolsetTP
{
      @Search.defaultSearchElement: true
  key Toolset,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_StatusVH', element: 'Status' } }]
      @ObjectModel.text.element: ['StatusName']
      Status,
      _Status.StatusName as StatusName,
      Responsible,
      @Search.defaultSearchElement: true
      Description,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
