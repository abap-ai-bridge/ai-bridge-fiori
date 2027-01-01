@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Processes'
define view entity ZI_AIB_ProcessVH
  as select from zaib_access
{
      @EndUserText.label: 'Process'
      @ObjectModel.text.element: ['Description']
  key access_id   as ProcessId,
      @EndUserText.label: 'Description'
      description as Description
}
where
  kind = 'P'
