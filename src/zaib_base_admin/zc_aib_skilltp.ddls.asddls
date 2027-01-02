@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Skills'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_AIB_SkillTP
  provider contract transactional_query
  as projection on ZR_AIB_SkillTP
{
      @Search.defaultSearchElement: true
  key SkillName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ToolsetVH', element: 'Toolset' } }]
      Toolset,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_StatusVH', element: 'Status' } }]
      @ObjectModel.text.element: ['StatusName']
      Status,
      _Status.StatusName as StatusName,
      @Search.defaultSearchElement: true
      Description,
      SkillText,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
