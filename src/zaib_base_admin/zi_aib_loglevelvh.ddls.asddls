@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Amount of Logging'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_LogLevelVH
  as select from I_Language
{
      @EndUserText.label: 'Log'
      @ObjectModel.text.element: ['LogLevelName']
  key cast( '' as abap.char( 1 ) ) as LogLevel,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Nicht festgelegt' else 'Not set' end as abap.char( 40 ) ) as LogLevelName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'F' as abap.char( 1 ) ) as LogLevel,
      cast( case Language when 'D' then 'Voll, mit Argumenten' else 'Full, with arguments' end as abap.char( 40 ) ) as LogLevelName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'S' as abap.char( 1 ) ) as LogLevel,
      cast( case Language when 'D' then 'Kurz, ohne Argumente' else 'Short, without arguments' end as abap.char( 40 ) ) as LogLevelName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'N' as abap.char( 1 ) ) as LogLevel,
      cast( case Language when 'D' then 'Ohne, nur Fehler und Schreiben' else 'None, only errors and writing' end as abap.char( 40 ) ) as LogLevelName
}
where
  Language = $session.system_language
