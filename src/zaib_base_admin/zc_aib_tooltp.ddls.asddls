@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Tools'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_AIB_ToolTP
  provider contract transactional_query
  as projection on ZR_AIB_ToolTP
{
      @Search.defaultSearchElement: true
  key ToolName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ToolsetVH', element: 'Toolset' } }]
      Toolset,
      ClassName,
      SourceView,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_StatusVH', element: 'Status' } }]
      @ObjectModel.text.element: ['StatusName']
      Status,
      _Status.StatusName as StatusName,
      MaxRows,
      @Search.defaultSearchElement: true
      Description,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt,
      QueryClass,
      QuerySource,
      ConfirmedBy,
      ConfirmedAt,
      _Field : redirected to composition child ZC_AIB_ToolFieldTP
}
