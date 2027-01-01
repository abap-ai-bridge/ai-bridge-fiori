@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Connections'
define view entity ZI_AIB_ConnectionVH
  as select from zaib_llm_conn
{
      @EndUserText.label: 'Connection'
      @ObjectModel.text.element: ['Description']
  key conn_id     as ConnectionId,
      @EndUserText.label: 'Description'
      description as Description
}
