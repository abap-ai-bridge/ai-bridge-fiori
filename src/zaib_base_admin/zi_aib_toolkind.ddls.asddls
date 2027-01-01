@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'AI Bridge: Kinds of Tools'
@Metadata.ignorePropagatedAnnotations: true
// The handler class decides the kind. The two generic ones are always there, the others come from the tools and their drafts.
// No sizeCategory #XS: the app would show a fixed list and refuse the name of a new handler class.
define view entity ZI_AIB_ToolKind
  as select from I_Language
{
      @EndUserText.label: 'Handler Class'
      @ObjectModel.text.element: ['ToolKind']
  key cast( 'ZCL_AIB_TOOL_VIEW' as abap.char( 30 ) ) as ClassName,
      @EndUserText.label: 'Kind'
      cast( case Language when 'D' then 'CDS-View' else 'CDS View' end as abap.char( 20 ) ) as ToolKind
}
where
  Language = $session.system_language
union select from I_Language
{
  key cast( 'ZCL_AIB_TOOL_QUERY' as abap.char( 30 ) ) as ClassName,
      cast( 'Custom Entity' as abap.char( 20 ) ) as ToolKind
}
where
  Language = $session.system_language
union select from zaib_tool as t
  inner join I_Language as l on l.Language = $session.system_language
{
  key t.class_name as ClassName,
      cast( case l.Language when 'D' then 'Eigener Code' else 'Own Code' end as abap.char( 20 ) ) as ToolKind
}
where
      t.class_name <> 'ZCL_AIB_TOOL_VIEW'
  and t.class_name <> 'ZCL_AIB_TOOL_QUERY'
union select from zaib_d_tool as t
  inner join I_Language as l on l.Language = $session.system_language
{
  key t.classname as ClassName,
      cast( case l.Language when 'D' then 'Eigener Code' else 'Own Code' end as abap.char( 20 ) ) as ToolKind
}
where
      t.classname <> 'ZCL_AIB_TOOL_VIEW'
  and t.classname <> 'ZCL_AIB_TOOL_QUERY'
