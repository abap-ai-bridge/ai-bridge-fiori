@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Status'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_StatusVH
  as select from I_Language
{
      @EndUserText.label: 'Status'
      @ObjectModel.text.element: ['StatusName']
  key cast( 'D' as abap.char( 1 ) ) as Status,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Entwurf' else 'Draft' end as abap.char( 40 ) ) as StatusName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'R' as abap.char( 1 ) ) as Status,
      cast( case Language when 'D' then 'Freigegeben' else 'Released' end as abap.char( 40 ) ) as StatusName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'P' as abap.char( 1 ) ) as Status,
      cast( case Language when 'D' then 'Veraltet' else 'Deprecated' end as abap.char( 40 ) ) as StatusName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'X' as abap.char( 1 ) ) as Status,
      cast( case Language when 'D' then 'Zurückgezogen' else 'Removed' end as abap.char( 40 ) ) as StatusName
}
where
  Language = $session.system_language
