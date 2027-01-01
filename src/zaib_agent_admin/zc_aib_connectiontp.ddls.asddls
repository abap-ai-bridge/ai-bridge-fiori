@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Connection'
@Metadata.allowExtensions: true
@Search.searchable: true
define root view entity ZC_AIB_ConnectionTP
  provider contract transactional_query
  as projection on ZR_AIB_ConnectionTP
{
      @Search.defaultSearchElement: true
  key ConnectionId,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_StatusVH', element: 'Status' } }]
      @ObjectModel.text.element: ['StatusName']
      Status,
      _Status.StatusName as StatusName,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_ApiFormatVH', element: 'ApiFormat' } }]
      @ObjectModel.text.element: ['ApiFormatName']
      ApiFormat,
      _ApiFormat.ApiFormatName as ApiFormatName,
      Destination,
      UrlPath,
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_AuthModeVH', element: 'AuthMode' } }]
      @ObjectModel.text.element: ['AuthModeName']
      AuthMode,
      _AuthMode.AuthModeName as AuthModeName,
      TimeoutSeconds,
      @Search.defaultSearchElement: true
      Description,
      LastChangedBy,
      LastChangedAt,
      LocalLastChangedAt
}
