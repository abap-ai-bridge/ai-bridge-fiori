@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Kind of Filter'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_FilterKindVH
  as select from I_Language
{
      @EndUserText.label: 'Filter'
      @ObjectModel.text.element: ['FilterKindName']
  key cast( '' as abap.char( 1 ) ) as FilterKind,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Ein Wert' else 'One value' end as abap.char( 40 ) ) as FilterKindName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'R' as abap.char( 1 ) ) as FilterKind,
      cast( case Language when 'D' then 'Bereich (von und bis)' else 'Range (From and To)' end as abap.char( 40 ) ) as FilterKindName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'L' as abap.char( 1 ) ) as FilterKind,
      cast( case Language when 'D' then 'Liste von Werten' else 'List of values' end as abap.char( 40 ) ) as FilterKindName
}
where
  Language = $session.system_language
