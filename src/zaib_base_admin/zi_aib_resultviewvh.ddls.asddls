@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Show the Result'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_ResultViewVH
  as select from I_Language
{
      @EndUserText.label: 'Show the Result'
      @ObjectModel.text.element: ['ResultViewName']
  key cast( '' as abap.char( 1 ) ) as ResultView,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Nur in der Antwort der KI' else 'Only in the answer of the AI' end as abap.char( 40 ) ) as ResultViewName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'T' as abap.char( 1 ) ) as ResultView,
      cast( case Language when 'D' then 'Auch als Tabelle im Chat' else 'Also as a table in the chat' end as abap.char( 40 ) ) as ResultViewName
}
where
  Language = $session.system_language
