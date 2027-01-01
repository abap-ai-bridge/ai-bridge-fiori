@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Toolsets'
define view entity ZI_AIB_ToolsetVH
  as select from zaib_toolset
{
      @EndUserText.label: 'Toolset'
      @ObjectModel.text.element: ['Description']
  key toolset     as Toolset,
      @EndUserText.label: 'Description'
      description as Description
}
