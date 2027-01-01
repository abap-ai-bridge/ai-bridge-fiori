@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Kind of an Access Point'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_AIB_AccessKindVH
  as select from I_Language
{
      @EndUserText.label: 'Kind'
      @ObjectModel.text.element: ['KindName']
  key cast( '' as abap.char( 1 ) ) as Kind,
      @EndUserText.label: 'Meaning'
      cast( case Language when 'D' then 'Server für KI-Clients' else 'Server for AI clients' end as abap.char( 40 ) ) as KindName
}
where
  Language = $session.system_language
union all select from I_Language
{
  key cast( 'P' as abap.char( 1 ) ) as Kind,
      cast( case Language when 'D' then 'Prozess, der ein Modell aufruft' else 'Process that calls a model' end as abap.char( 40 ) ) as KindName
}
where
  Language = $session.system_language
