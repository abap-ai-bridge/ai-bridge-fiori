@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Kind of a Locked Object'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_LockKindVH
  as select from I_Language
{
      @EndUserText.label: 'Kind'
      @ObjectModel.text.element: ['ObjectKindName']
  key cast( 'A' as abap.char( 1 ) ) as ObjectKind,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Zugangspunkt' else 'Access point' end as abap.char( 40 ) ) as ObjectKindName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'S' as abap.char( 1 ) ) as ObjectKind,
      cast( 'Toolset' as abap.char( 40 ) ) as ObjectKindName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'T' as abap.char( 1 ) ) as ObjectKind,
      cast( 'Tool' as abap.char( 40 ) ) as ObjectKindName
}
where
  Language = $session.system_language
