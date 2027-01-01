@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Tools'
define view entity ZI_AIB_ToolVH
  as select from zaib_tool
{
      @EndUserText.label: 'Tool'
      @ObjectModel.text.element: ['Description']
  key tool_name   as ToolName,
      @EndUserText.label: 'Toolset'
      toolset     as Toolset,
      @EndUserText.label: 'Description'
      description as Description
}
