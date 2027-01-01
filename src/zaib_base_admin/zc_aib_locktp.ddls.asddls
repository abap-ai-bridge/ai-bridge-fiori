@AccessControl.authorizationCheck: #MANDATORY
@EndUserText.label: 'AI Bridge: Maintain Locks'
@Metadata.allowExtensions: true
define root view entity ZC_AIB_LockTP
  provider contract transactional_query
  as projection on ZR_AIB_LockTP
{
      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_LockKindVH', element: 'ObjectKind' } }]
      @ObjectModel.text.element: ['ObjectKindName']
  key ObjectKind,
  key ObjectName,
      // needed by the inherited access condition
      ObjectNameUpper,
      _Kind.ObjectKindName as ObjectKindName,
      Reason,
      LockedBy,
      LockedAt
}
