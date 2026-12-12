import 'dart:typed_data';

import 'ooxml.dart';

/// Bir slayt: kapak (başlık + alt başlık) ya da başlık + madde listesi ve/veya tablo.
class PptxSlide {
  const PptxSlide({required this.title, this.bullets = const [], this.table = const [], this.note = ''})
      : cover = false,
        subtitle = '';
  const PptxSlide.cover({required this.title, this.subtitle = ''})
      : cover = true,
        bullets = const [],
        table = const [],
        note = '';
  final bool cover;
  final String title;
  final String subtitle;
  final List<String> bullets;

  /// İlk satır sütun başlığıdır.
  final List<List<String>> table;

  /// Slaytın altındaki küçük açıklama satırı.
  final String note;
}

const _w = 12192000, _h = 6858000;
const _blue = '2563EB', _dark = '0F172A', _grey = '64748B';
const _ns = 'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
    'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"';
const _rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

String _run(String t, {int sz = 1800, bool b = false, String color = _dark}) =>
    '<a:r><a:rPr lang="en-US" sz="$sz"${b ? ' b="1"' : ''} dirty="0"><a:solidFill><a:srgbClr val="$color"/></a:solidFill>'
    '</a:rPr><a:t>${xmlEsc(t)}</a:t></a:r>';

String _box(int id, String name, int x, int y, int cx, int cy, String paras, {String anchor = 't', String? fill}) =>
    '<p:sp><p:nvSpPr><p:cNvPr id="$id" name="$name"/><p:cNvSpPr txBox="1"/><p:nvPr/></p:nvSpPr>'
    '<p:spPr><a:xfrm><a:off x="$x" y="$y"/><a:ext cx="$cx" cy="$cy"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom>'
    '${fill == null ? '<a:noFill/>' : '<a:solidFill><a:srgbClr val="$fill"/></a:solidFill>'}</p:spPr>'
    '<p:txBody><a:bodyPr wrap="square" lIns="91440" tIns="45720" rIns="91440" bIns="45720" anchor="$anchor"><a:normAutofit/></a:bodyPr>'
    '<a:lstStyle/>$paras</p:txBody></p:sp>';

String _para(String runs, {String algn = 'l', int spaceAfter = 0}) =>
    '<a:p><a:pPr algn="$algn">${spaceAfter > 0 ? '<a:spcAft><a:spcPts val="$spaceAfter"/></a:spcAft>' : ''}</a:pPr>$runs</a:p>';

String _cell(String t, {required bool head, required int sz, bool shade = false}) =>
    '<a:tc><a:txBody><a:bodyPr/><a:lstStyle/><a:p>${_run(t, sz: sz, b: head, color: head ? 'FFFFFF' : _dark)}</a:p></a:txBody>'
    '<a:tcPr marL="68580" marR="68580" marT="34290" marB="34290">'
    '${[
      'lnL',
      'lnR',
      'lnT',
      'lnB'
    ].map((l) => '<a:$l w="6350"><a:solidFill><a:srgbClr val="CBD5E1"/></a:solidFill></a:$l>').join()}'
    '<a:solidFill><a:srgbClr val="${head ? _blue : (shade ? 'EFF6FF' : 'FFFFFF')}"/></a:solidFill></a:tcPr></a:tc>';

String _table(int id, List<List<String>> rows, int y, int maxH) {
  final cols = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
  const x = 457200, cx = _w - 2 * 457200;
  final first = cols > 1 ? (cx * 0.3).round() : cx;
  final other = cols > 1 ? ((cx - first) / (cols - 1)).floor() : 0;
  final rowH = (maxH / rows.length).clamp(280000, 420000).round();
  final sz = rows.length > 10 ? 1100 : (rows.length > 7 ? 1200 : 1400);
  final b = StringBuffer('<p:graphicFrame><p:nvGraphicFramePr><p:cNvPr id="$id" name="Table $id"/>'
      '<p:cNvGraphicFramePr><a:graphicFrameLocks noGrp="1"/></p:cNvGraphicFramePr><p:nvPr/></p:nvGraphicFramePr>'
      '<p:xfrm><a:off x="$x" y="$y"/><a:ext cx="$cx" cy="${rowH * rows.length}"/></p:xfrm>'
      '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/table"><a:tbl>'
      '<a:tblPr firstRow="1" bandRow="1"/><a:tblGrid>');
  for (var c = 0; c < cols; c++) {
    b.write('<a:gridCol w="${c == 0 ? first : other}"/>');
  }
  b.write('</a:tblGrid>');
  for (final (r, row) in rows.indexed) {
    b.write('<a:tr h="$rowH">');
    for (var c = 0; c < cols; c++) {
      b.write(_cell(c < row.length ? row[c] : '', head: r == 0, sz: sz, shade: r.isEven));
    }
    b.write('</a:tr>');
  }
  b.write('</a:tbl></a:graphicData></a:graphic></p:graphicFrame>');
  return b.toString();
}

String _slideXml(PptxSlide s) {
  final shapes = StringBuffer();
  if (s.cover) {
    shapes.write(_box(2, 'Band', 0, 0, _w, 228600, '<a:p><a:endParaRPr lang="en-US"/></a:p>', fill: _blue));
    shapes.write(_box(3, 'Title', 685800, 2057400, _w - 1371600, 1371600,
        _para(_run(s.title, sz: 4000, b: true, color: _blue), algn: 'ctr'),
        anchor: 'b'));
    if (s.subtitle.isNotEmpty) {
      shapes.write(_box(4, 'Subtitle', 685800, 3528000, _w - 1371600, 1371600,
          s.subtitle.split('\n').map((l) => _para(_run(l, sz: 2000, color: _grey), algn: 'ctr')).join()));
    }
  } else {
    shapes.write(_box(2, 'Band', 0, 0, 152400, _h, '<a:p><a:endParaRPr lang="en-US"/></a:p>', fill: _blue));
    shapes.write(_box(
        3, 'Title', 457200, 228600, _w - 914400, 838200, _para(_run(s.title, sz: 2800, b: true, color: _dark)),
        anchor: 'ctr'));
    var y = 1143000;
    final bottom = _h - (s.note.isEmpty ? 342900 : 685800);
    if (s.bullets.isNotEmpty) {
      final sz = s.bullets.length > 10 ? 1400 : (s.bullets.length > 6 ? 1600 : 1800);
      final h = s.table.isEmpty ? bottom - y : (s.bullets.length * sz * 254 * 1.4).round().clamp(400000, 2000000);
      shapes.write(_box(4, 'Body', 457200, y, _w - 914400, h,
          s.bullets.map((t) => _para(_run('• $t', sz: sz), spaceAfter: 600)).join()));
      y += h + 114300;
    }
    if (s.table.isNotEmpty) shapes.write(_table(5, s.table, y, bottom - y));
    if (s.note.isNotEmpty) {
      shapes.write(
          _box(6, 'Note', 457200, _h - 609600, _w - 914400, 457200, _para(_run(s.note, sz: 1200, color: _grey))));
    }
  }
  return '$xmlHead<p:sld $_ns><p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>'
      '<p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>'
      '$shapes</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>';
}

const _emptyTree = '<p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>'
    '<p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>'
    '</p:spTree></p:cSld>';

const _master = '$xmlHead<p:sldMaster $_ns>$_emptyTree'
    '<p:clrMap bg1="lt1" tx1="dk1" bg2="lt2" tx2="dk2" accent1="accent1" accent2="accent2" accent3="accent3" '
    'accent4="accent4" accent5="accent5" accent6="accent6" hlink="hlink" folHlink="folHlink"/>'
    '<p:sldLayoutIdLst><p:sldLayoutId id="2147483649" r:id="rId1"/></p:sldLayoutIdLst></p:sldMaster>';

const _layout = '$xmlHead<p:sldLayout $_ns type="blank" preserve="1">'
    '<p:cSld name="Blank"><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr>'
    '<p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>'
    '</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>';

String _clr(String n, String v) => '<a:$n><a:srgbClr val="$v"/></a:$n>';
String _ln(int w) => '<a:ln w="$w"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill></a:ln>';
const _phFill = '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill>';

final _theme = '$xmlHead<a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="China Travel">'
    '<a:themeElements><a:clrScheme name="China Travel">'
    '<a:dk1><a:sysClr val="windowText" lastClr="000000"/></a:dk1><a:lt1><a:sysClr val="window" lastClr="FFFFFF"/></a:lt1>'
    '${_clr('dk2', _dark)}${_clr('lt2', 'F1F5F9')}${_clr('accent1', _blue)}${_clr('accent2', '10B981')}'
    '${_clr('accent3', 'F59E0B')}${_clr('accent4', 'EF4444')}${_clr('accent5', '8B5CF6')}${_clr('accent6', '14B8A6')}'
    '${_clr('hlink', _blue)}${_clr('folHlink', '7C3AED')}</a:clrScheme>'
    '<a:fontScheme name="China Travel"><a:majorFont><a:latin typeface="Calibri"/><a:ea typeface=""/><a:cs typeface=""/></a:majorFont>'
    '<a:minorFont><a:latin typeface="Calibri"/><a:ea typeface=""/><a:cs typeface=""/></a:minorFont></a:fontScheme>'
    '<a:fmtScheme name="China Travel"><a:fillStyleLst>$_phFill$_phFill$_phFill</a:fillStyleLst>'
    '<a:lnStyleLst>${_ln(6350)}${_ln(12700)}${_ln(19050)}</a:lnStyleLst>'
    '<a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle><a:effectStyle><a:effectLst/></a:effectStyle>'
    '<a:effectStyle><a:effectLst/></a:effectStyle></a:effectStyleLst>'
    '<a:bgFillStyleLst>$_phFill$_phFill$_phFill</a:bgFillStyleLst></a:fmtScheme></a:themeElements></a:theme>';

/// PowerPoint sunumu (16:9, elle OOXML).
Uint8List buildPptx(List<PptxSlide> slides, {String title = '', String creator = '', DateTime? created}) {
  final n = slides.length;
  const relsNs = 'xmlns="http://schemas.openxmlformats.org/package/2006/relationships"';
  return zipPackage({
    '[Content_Types].xml': '$xmlHead<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>'
        '<Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>'
        '<Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>'
        '<Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>'
        '<Override PartName="/ppt/presProps.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presProps+xml"/>'
        '<Override PartName="/ppt/viewProps.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.viewProps+xml"/>'
        '<Override PartName="/ppt/tableStyles.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.tableStyles+xml"/>'
        '${[
      for (var i = 1; i <= n; i++)
        '<Override PartName="/ppt/slides/slide$i.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>'
    ].join()}'
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
        '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>'
        '</Types>',
    '_rels/.rels': '$xmlHead<Relationships $relsNs>'
        '<Relationship Id="rId1" Type="$_rel/officeDocument" Target="ppt/presentation.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        '<Relationship Id="rId3" Type="$_rel/extended-properties" Target="docProps/app.xml"/>'
        '</Relationships>',
    'ppt/presentation.xml': '$xmlHead<p:presentation $_ns saveSubsetFonts="1">'
        '<p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst>'
        '<p:sldIdLst>${[
      for (var i = 1; i <= n; i++) '<p:sldId id="${255 + i}" r:id="rId${i + 4}"/>'
    ].join()}</p:sldIdLst>'
        '<p:sldSz cx="$_w" cy="$_h"/><p:notesSz cx="6858000" cy="9144000"/><p:defaultTextStyle/></p:presentation>',
    'ppt/_rels/presentation.xml.rels': '$xmlHead<Relationships $relsNs>'
        '<Relationship Id="rId1" Type="$_rel/slideMaster" Target="slideMasters/slideMaster1.xml"/>'
        '<Relationship Id="rId2" Type="$_rel/theme" Target="theme/theme1.xml"/>'
        '<Relationship Id="rId3" Type="$_rel/presProps" Target="presProps.xml"/>'
        '<Relationship Id="rId4" Type="$_rel/viewProps" Target="viewProps.xml"/>'
        '${[
      for (var i = 1; i <= n; i++) '<Relationship Id="rId${i + 4}" Type="$_rel/slide" Target="slides/slide$i.xml"/>'
    ].join()}'
        '<Relationship Id="rId${n + 5}" Type="$_rel/tableStyles" Target="tableStyles.xml"/>'
        '</Relationships>',
    'ppt/presProps.xml': '$xmlHead<p:presentationPr $_ns/>',
    'ppt/viewProps.xml':
        '$xmlHead<p:viewPr $_ns><p:normalViewPr><p:restoredLeft sz="15620"/><p:restoredTop sz="94660"/>'
            '</p:normalViewPr><p:gridSpacing cx="76200" cy="76200"/></p:viewPr>',
    'ppt/tableStyles.xml': '$xmlHead<a:tblStyleLst xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
        'def="{5C22544A-7EE6-4342-B048-85BDC9FD1C3A}"/>',
    'ppt/slideMasters/slideMaster1.xml': _master,
    'ppt/slideMasters/_rels/slideMaster1.xml.rels': '$xmlHead<Relationships $relsNs>'
        '<Relationship Id="rId1" Type="$_rel/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>'
        '<Relationship Id="rId2" Type="$_rel/theme" Target="../theme/theme1.xml"/></Relationships>',
    'ppt/slideLayouts/slideLayout1.xml': _layout,
    'ppt/slideLayouts/_rels/slideLayout1.xml.rels': '$xmlHead<Relationships $relsNs>'
        '<Relationship Id="rId1" Type="$_rel/slideMaster" Target="../slideMasters/slideMaster1.xml"/></Relationships>',
    'ppt/theme/theme1.xml': _theme,
    for (var i = 0; i < n; i++) ...{
      'ppt/slides/slide${i + 1}.xml': _slideXml(slides[i]),
      'ppt/slides/_rels/slide${i + 1}.xml.rels': '$xmlHead<Relationships $relsNs>'
          '<Relationship Id="rId1" Type="$_rel/slideLayout" Target="../slideLayouts/slideLayout1.xml"/></Relationships>',
    },
    'docProps/core.xml': coreXml(title: title, creator: creator, created: created ?? DateTime(2026)),
    'docProps/app.xml': appXml,
  });
}
