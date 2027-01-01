@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Access Points'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_AIB_AccessTP
  provider contract transactional_query
  as projection on ZR_AIB_AccessTP
{
      @Search.defaultSearchElement: true
  key AccessId,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_AccessKindVH', element: 'Kind' } }]
      @ObjectModel.text.element: ['KindName']
      Kind,
      _Kind.KindName     as KindName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_StatusVH', element: 'Status' } }]
      @ObjectModel.text.element: ['StatusName']
      Status,
      _Status.StatusName as StatusName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_Language', element: 'Language' } }]
      Language,
      CallsPerMin,
      MayWrite,
      Responsible,
      @Search.defaultSearchElement: true
      Description,
      Instructions,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_LogLevelVH', element: 'LogLevel' } }]
      @ObjectModel.text.element: ['LogSapName']
      LogSap,
      _LogSap.LogLevelName as LogSapName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_LogLevelVH', element: 'LogLevel' } }]
      @ObjectModel.text.element: ['LogEdgeName']
      LogEdge,
      _LogEdge.LogLevelName as LogEdgeName,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt,
      _Toolset : redirected to composition child ZC_AIB_AccessToolsetTP,
      _Tool    : redirected to composition child ZC_AIB_AccessToolTP
}
