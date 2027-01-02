@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Ask Before a Change'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_ConfirmationVH
  as select from I_Language
{
      @EndUserText.label: 'Ask Before a Change'
      @ObjectModel.text.element: ['ConfirmationName']
  key cast( '' as abap.char( 1 ) ) as Confirmation,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Wenn der Client fragen kann' else 'If the client can ask' end as abap.char( 40 ) ) as ConfirmationName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'M' as abap.char( 1 ) ) as Confirmation,
      cast( case Language when 'D' then 'Immer, sonst nicht ausführen' else 'Always, otherwise do not run' end as abap.char( 40 ) ) as ConfirmationName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'A' as abap.char( 1 ) ) as Confirmation,
      cast( case Language when 'D' then 'Immer, Freigabe auf einer SAP-Seite' else 'Always, approval on a page in SAP' end as abap.char( 40 ) ) as ConfirmationName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'N' as abap.char( 1 ) ) as Confirmation,
      cast( case Language when 'D' then 'Nie' else 'Never' end as abap.char( 40 ) ) as ConfirmationName
}
where
  Language = $session.system_language
