@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Role of a Field'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_FieldRoleVH
  as select from I_Language
{
      @EndUserText.label: 'Role'
      @ObjectModel.text.element: ['FieldRoleName']
  key cast( '' as abap.char( 1 ) ) as FieldRole,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Nur Ausgabe' else 'Output only' end as abap.char( 40 ) ) as FieldRoleName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'O' as abap.char( 1 ) ) as FieldRole,
      cast( case Language when 'D' then 'Optionaler Filter' else 'Optional filter' end as abap.char( 40 ) ) as FieldRoleName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'R' as abap.char( 1 ) ) as FieldRole,
      cast( case Language when 'D' then 'Pflichtfilter' else 'Mandatory filter' end as abap.char( 40 ) ) as FieldRoleName
}
where
  Language = $session.system_language
