@EndUserText.label: 'AI Bridge: Input for a Lock'
define abstract entity ZA_AIB_Lock
{
  @EndUserText.label: 'Kind'
  @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_LockKindVH', element: 'ObjectKind' } }]
  ObjectKind : abap.char( 1 );
  @EndUserText.label: 'Name'
  @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_AIB_LockObjectVH', element: 'ObjectName' },
                                       additionalBinding: [{ localElement: 'ObjectKind', element: 'ObjectKind' }] }]
  ObjectName : abap.char( 40 );
  @EndUserText.label: 'Reason'
  Reason     : abap.char( 120 );
}
