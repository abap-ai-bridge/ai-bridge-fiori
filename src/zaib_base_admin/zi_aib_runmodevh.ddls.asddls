@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: How the Call Runs'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_RunModeVH
  as select from I_Language
{
      @EndUserText.label: 'How the Call Runs'
      @ObjectModel.text.element: ['RunModeName']
  key cast( '' as abap.char( 1 ) ) as RunMode,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Direkt, der Client wartet' else 'Directly, the client waits' end as abap.char( 40 ) ) as RunModeName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'B' as abap.char( 1 ) ) as RunMode,
      cast( case Language when 'D' then 'Im Hintergrund, wenn der Client das kann' else 'In the background if the client can' end as abap.char( 40 ) ) as RunModeName
}
where
  Language = $session.system_language
