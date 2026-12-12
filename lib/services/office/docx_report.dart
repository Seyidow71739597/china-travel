/// Okuma amaçlı Word raporları (cevaplar, teklif, karar): başlık, bilgi tablosu ve bloklar.
library;

import 'dart:typed_data';

import '../docx/questionnaire_docx.dart' show imageSize;
import 'ooxml.dart';

sealed class ReportBlock {
  const ReportBlock();
}

class RHeading extends ReportBlock {
  const RHeading(this.text);
  final String text;
}

class RText extends ReportBlock {
  const RText(this.text, {this.muted = false});
  final String text;
  final bool muted;
}

/// Çok sütunlu tablo; ilk satır başlıktır.
class RGrid extends ReportBlock {
  const RGrid(this.rows);
  final List<List<String>> rows;
}

class RBullets extends ReportBlock {
  const RBullets(this.items);
  final List<String> items;
}

class ReportDoc {
  const ReportDoc({
    required this.title,
    required this.companyName,
    required this.companyContact,
    required this.meta,
    required this.blocks,
    this.logo,
    this.date,
  });
  final String title;
  final String companyName;
  final String companyContact;
  final Uint8List? logo;

  /// Başlığın altındaki iki sütunlu bilgi tablosu.
  final List<(String, String)> meta;
  final List<ReportBlock> blocks;
  final DateTime? date;
}

const _border = '<w:top w:val="single" w:sz="4" w:color="D1D5DB"/><w:left w:val="single" w:sz="4" w:color="D1D5DB"/>'
    '<w:bottom w:val="single" w:sz="4" w:color="D1D5DB"/><w:right w:val="single" w:sz="4" w:color="D1D5DB"/>'
    '<w:insideH w:val="single" w:sz="4" w:color="D1D5DB"/><w:insideV w:val="single" w:sz="4" w:color="D1D5DB"/>';
const _pageW = 9638; // A4, 2 sm kenar boşluğu

String _run(String text, {bool bold = false, bool italic = false, String? color, int? size}) {
  final pr = StringBuffer();
  if (bold) pr.write('<w:b/>');
  if (italic) pr.write('<w:i/>');
  if (color != null) pr.write('<w:color w:val="$color"/>');
  if (size != null) pr.write('<w:sz w:val="$size"/><w:szCs w:val="$size"/>');
  final rPr = pr.isEmpty ? '' : '<w:rPr>$pr</w:rPr>';
  final t = [for (final p in text.split('\n')) '<w:t xml:space="preserve">${xmlEsc(p)}</w:t>'].join('<w:br/>');
  return '<w:r>$rPr$t</w:r>';
}

String _p(String runs, {String? style, int? after}) {
  final pr = [
    if (style != null) '<w:pStyle w:val="$style"/>',
    if (after != null) '<w:spacing w:after="$after"/>',
  ].join();
  return '<w:p>${pr.isEmpty ? '' : '<w:pPr>$pr</w:pPr>'}$runs</w:p>';
}

String _tc(String text, int w, {String? fill, bool bold = false, String? color, int? size}) =>
    '<w:tc><w:tcPr><w:tcW w:w="$w" w:type="dxa"/>${fill == null ? '' : '<w:shd w:val="clear" w:color="auto" w:fill="$fill"/>'}'
    '</w:tcPr>${_p(_run(text, bold: bold, color: color, size: size), after: 0)}</w:tc>';

String _tbl(List<int> widths, String rows) =>
    '<w:tbl><w:tblPr><w:tblW w:w="5000" w:type="pct"/><w:tblBorders>$_border</w:tblBorders>'
    '<w:tblCellMar><w:top w:w="40" w:type="dxa"/><w:bottom w:w="40" w:type="dxa"/></w:tblCellMar></w:tblPr>'
    '<w:tblGrid>${widths.map((w) => '<w:gridCol w:w="$w"/>').join()}</w:tblGrid>$rows</w:tbl>';

String _meta(List<(String, String)> rows) => _tbl([2800, _pageW - 2800],
    rows.map((r) => '<w:tr>${_tc(r.$1, 2800, fill: 'F3F4F6', bold: true)}${_tc(r.$2, _pageW - 2800)}</w:tr>').join());

String _grid(List<List<String>> rows) {
  final cols = rows.fold<int>(0, (m, r) => r.length > m ? r.length : m);
  if (cols == 0) return '';
  final first = cols == 1 ? _pageW : (cols <= 3 ? (_pageW * 0.4).round() : (_pageW * 0.28).round());
  final other = cols == 1 ? 0 : ((_pageW - first) / (cols - 1)).floor();
  final widths = [first, for (var i = 1; i < cols; i++) other];
  final size = cols > 5 ? 16 : (cols > 3 ? 18 : null);
  final b = StringBuffer();
  for (final (r, row) in rows.indexed) {
    // başlık satırı her sayfada tekrarlanır
    b.write(r == 0 ? '<w:tr><w:trPr><w:tblHeader/></w:trPr>' : '<w:tr>');
    for (var c = 0; c < cols; c++) {
      final t = c < row.length ? row[c] : '';
      b.write(r == 0
          ? _tc(t, widths[c], fill: '2563EB', bold: true, color: 'FFFFFF', size: size)
          : _tc(t, widths[c], fill: r.isEven ? 'F8FAFF' : null, bold: c == 0, size: size));
    }
    b.write('</w:tr>');
  }
  return _tbl(widths, b.toString());
}

String _logoRun((int, int) size) {
  const h = 540000;
  final w = (h * size.$1 / size.$2).round().clamp(1, 3600000);
  return '<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="$w" cy="$h"/>'
      '<wp:docPr id="1" name="Logo"/><wp:cNvGraphicFramePr><a:graphicFrameLocks noChangeAspect="1"/></wp:cNvGraphicFramePr>'
      '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:pic>'
      '<pic:nvPicPr><pic:cNvPr id="0" name="logo"/><pic:cNvPicPr/></pic:nvPicPr>'
      '<pic:blipFill><a:blip r:embed="rIdLogo"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
      '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$w" cy="$h"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr>'
      '</pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r>';
}

String _document(ReportDoc d, (int, int)? logoSize) {
  final b = StringBuffer();
  if (logoSize != null) b.write(_p(_logoRun(logoSize)));
  if (d.companyName.isNotEmpty) b.write(_p(_run(d.companyName, bold: true, size: 28)));
  if (d.companyContact.isNotEmpty) b.write(_p(_run(d.companyContact, color: '6B7280', size: 18)));
  b.write(_p(_run(d.title), style: 'Title'));
  if (d.meta.isNotEmpty) {
    b.write(_meta(d.meta));
    b.write(_p(''));
  }
  for (final block in d.blocks) {
    switch (block) {
      case RHeading(:final text):
        b.write(_p(_run(text), style: 'Heading1'));
      case RText(:final text, :final muted):
        b.write(_p(_run(text, italic: muted, color: muted ? '4B5563' : null)));
      case RGrid(:final rows):
        if (rows.isEmpty) break;
        b.write(_grid(rows));
        b.write(_p('', after: 60));
      case RBullets(:final items):
        for (final i in items) {
          b.write(_p(_run('• $i'), after: 40));
        }
    }
  }
  const sect = '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
      '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="709" w:footer="709" w:gutter="0"/></w:sectPr>';
  return '$xmlHead<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
      'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
      'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
      'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
      '<w:body>$b$sect</w:body></w:document>';
}

const _styles = '$xmlHead<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
    '<w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri" '
    'w:eastAsia="Microsoft YaHei"/><w:sz w:val="22"/><w:szCs w:val="22"/></w:rPr></w:rPrDefault>'
    '<w:pPrDefault><w:pPr><w:spacing w:after="120" w:line="264" w:lineRule="auto"/></w:pPr></w:pPrDefault></w:docDefaults>'
    '<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/></w:style>'
    '<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:basedOn w:val="Normal"/>'
    '<w:pPr><w:spacing w:before="240" w:after="240"/></w:pPr><w:rPr><w:b/><w:color w:val="0B1533"/><w:sz w:val="40"/></w:rPr></w:style>'
    '<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/>'
    '<w:pPr><w:keepNext/><w:spacing w:before="360" w:after="120"/><w:outlineLvl w:val="0"/></w:pPr>'
    '<w:rPr><w:b/><w:color w:val="2563EB"/><w:sz w:val="28"/></w:rPr></w:style>'
    '</w:styles>';

Uint8List buildReportDocx(ReportDoc d) {
  final logo = d.logo;
  final size = logo == null ? null : imageSize(logo);
  final logoExt = size == null ? null : (logo![0] == 0x89 ? 'png' : 'jpeg');
  return zipPackage({
    '[Content_Types].xml': '$xmlHead<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Default Extension="png" ContentType="image/png"/><Default Extension="jpeg" ContentType="image/jpeg"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
        '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>'
        '</Types>',
    '_rels/.rels': '$xmlHead<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>'
        '</Relationships>',
    'word/_rels/document.xml.rels':
        '$xmlHead<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
            '${logoExt == null ? '' : '<Relationship Id="rIdLogo" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/logo.$logoExt"/>'}'
            '</Relationships>',
    'word/document.xml': _document(d, size),
    'word/styles.xml': _styles,
    'docProps/core.xml': coreXml(title: d.title, creator: d.companyName, created: d.date ?? DateTime(2026)),
    'docProps/app.xml': appXml,
  }, {
    if (logoExt != null) 'word/media/logo.$logoExt': logo!,
  });
}
