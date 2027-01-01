@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Data Protection of a Field'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_ProtectionVH
  as select from I_Language
{
      @EndUserText.label: 'Data Protection'
      @ObjectModel.text.element: ['ProtectionName']
  key cast( '' as abap.char( 1 ) ) as Protection,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Nicht festgelegt' else 'Not decided' end as abap.char( 40 ) ) as ProtectionName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'C' as abap.char( 1 ) ) as Protection,
      cast( case Language when 'D' then 'Echter Wert' else 'Real value' end as abap.char( 40 ) ) as ProtectionName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'P' as abap.char( 1 ) ) as Protection,
      cast( case Language when 'D' then 'Platzhalter' else 'Placeholder' end as abap.char( 40 ) ) as ProtectionName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'N' as abap.char( 1 ) ) as Protection,
      cast( case Language when 'D' then 'Name, nur für den Menschen' else 'Name, only for the person' end as abap.char( 40 ) ) as ProtectionName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'R' as abap.char( 1 ) ) as Protection,
      cast( case Language when 'D' then 'Nur ungefähr' else 'Roughly' end as abap.char( 40 ) ) as ProtectionName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'X' as abap.char( 1 ) ) as Protection,
      cast( case Language when 'D' then 'Ausgeblendet' else 'Hidden' end as abap.char( 40 ) ) as ProtectionName
}
where
  Language = $session.system_language
