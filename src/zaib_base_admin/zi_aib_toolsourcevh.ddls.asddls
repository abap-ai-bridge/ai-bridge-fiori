@EndUserText.label: 'AI Bridge: Sources of Tools'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_AIB_SOURCE_HELP'
@Search.searchable: true
// A union of CDS views is not possible: local classes are in no table, and the tables with the views are not released
define custom entity ZI_AIB_ToolSourceVH
{
      @EndUserText.label: 'Source'
      @Search.defaultSearchElement: true
  key SourceName  : abap.char( 30 );
      // Decides what the list shows: CDS views, custom entities or the local classes of this class
      @EndUserText.label: 'Handler Class'
  key ClassName   : abap.char( 30 );
      @EndUserText.label: 'Description'
      Description : abap.char( 60 );
}
