@EndUserText.label: 'AI Bridge: Input for Tools from a Service'
define root abstract entity ZA_AIB_ServiceTools
{
  @EndUserText.label: 'Toolset'
  @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ToolsetVH', element: 'Toolset' } }]
  Toolset           : abap.char( 30 );
  @EndUserText.label: 'Service Definition'
  ServiceDefinition : abap.char( 40 );
  @EndUserText.label: 'Only This Entity'
  @EndUserText.quickInfo: 'Empty: tools for all entities of the service'
  EntityName        : abap.char( 40 );
  @EndUserText.label: 'Start of the Tool Names'
  @EndUserText.quickInfo: 'Empty: name of the toolset'
  ToolPrefix        : abap.char( 20 );
}
