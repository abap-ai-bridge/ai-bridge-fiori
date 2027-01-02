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
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ToolKind', element: 'ClassName' } }]
      @ObjectModel.text.element: ['ToolKind']
      ClassName,
      _Kind.ToolKind as ToolKind,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ToolSourceVH', element: 'SourceName' },
                                           additionalBinding: [{ localElement: 'ClassName', element: 'ClassName',
                                                                 usage: #FILTER }] }]
      SourceView,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_StatusVH', element: 'Status' } }]
      @ObjectModel.text.element: ['StatusName']
      Status,
      _Status.StatusName as StatusName,
      MaxRows,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ConfirmationVH', element: 'Confirmation' } }]
      @ObjectModel.text.element: ['ConfirmationName']
      Confirmation,
      _Confirmation.ConfirmationName as ConfirmationName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ResultViewVH', element: 'ResultView' } }]
      @ObjectModel.text.element: ['ResultViewName']
      ResultView,
      _ResultView.ResultViewName as ResultViewName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_RunModeVH', element: 'RunMode' } }]
      @ObjectModel.text.element: ['RunModeName']
      RunMode,
      _RunMode.RunModeName as RunModeName,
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
