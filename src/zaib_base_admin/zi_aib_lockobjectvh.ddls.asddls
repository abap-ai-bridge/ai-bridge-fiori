@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'AI Bridge: Objects That Can Be Locked'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_AIB_LockObjectVH
  as select from zaib_access
{
      @EndUserText.label: 'Kind'
  key cast( 'A' as abap.char( 1 ) ) as ObjectKind,
      @EndUserText.label: 'Name'
  key cast( access_id as abap.char( 40 ) ) as ObjectName,
      @UI.hidden: true
      upper( cast( access_id as abap.char( 40 ) ) ) as ObjectNameUpper,
      @EndUserText.label: 'Description'
      cast( description as abap.char( 255 ) ) as Description
}
union all select from zaib_toolset
{
  key cast( 'S' as abap.char( 1 ) ) as ObjectKind,
  key cast( toolset as abap.char( 40 ) ) as ObjectName,
      upper( cast( toolset as abap.char( 40 ) ) ) as ObjectNameUpper,
      cast( description as abap.char( 255 ) ) as Description
}
union all select from zaib_tool
{
  key cast( 'T' as abap.char( 1 ) ) as ObjectKind,
  key cast( tool_name as abap.char( 40 ) ) as ObjectName,
      upper( cast( tool_name as abap.char( 40 ) ) ) as ObjectNameUpper,
      cast( description as abap.char( 255 ) ) as Description
}
