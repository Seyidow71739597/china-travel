/// Firmaya özel Word soru formu (DOCX), paket kullanmadan elle OOXML.
///
/// Her sorunun cevap alanı bir içerik denetimidir (`w:sdt`); etiketi `ct:q:<soru id>`
/// (firmaya özel ek soruda `ct:x:<soru id>`). Görünür `[Q-xxxxxxxx]` referansı etiket
/// kaybolursa eşleştirme içindir. Form, sürüm ve firma kimlikleri belgenin özel
/// özelliklerinde (`docProps/custom.xml`) durur.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../../models/procurement.dart';
import '../../models/qa.dart';

/// Belgedeki sabit metinler (uygulamanın dilinde; çeviri arayüzde yapılır).
class WordLabels {
  const WordLabels({
    required this.title,
    required this.project,
    required this.refNo,
    required this.line,
    required this.supplier,
    required this.version,
    required this.date,
    required this.intro,
    required this.placeholder,
    required this.unit,
    required this.yesNo,
    required this.chooseOne,
    required this.chooseMany,
    required this.dateHint,
    required this.numberHint,
    required this.required,
    required this.extras,
    required this.noGroup,
  });

  final String title;
  final String project;
  final String refNo;
  final String line;
  final String supplier;
  final String version;
  final String date;
  final String intro;
  final String placeholder;
  final String unit;
  final String yesNo;
  final String chooseOne;
  final String chooseMany;
  final String dateHint;
  final String numberHint;
  final String required;
  final String extras;
  final String noGroup;
}

class QuestionnaireDocData {
  const QuestionnaireDocData({
    required this.company,
    required this.projectId,
    required this.projectName,
    required this.refNo,
    required this.lineId,
    required this.lineName,
    required this.supplierId,
    required this.supplierName,
    required this.issueId,
    required this.version,
    required this.date,
    required this.labels,
    this.supplierNameZh = '',
    this.extras = const [],
    this.logo,
  });

  final CompanyProfile company;
  final Uint8List? logo;
  final String projectId;
  final String projectName;
  final String refNo;
  final String lineId;
  final String lineName;
  final String supplierId;
  final String supplierName;
  final String supplierNameZh;
  final String issueId;
  final QuestionnaireVersion version;
  final List<FormQuestion> extras;
  final DateTime date;
  final WordLabels labels;
}

/// Görünür soru referansı: `[Q-` + id'nin ilk 8 harfi + `]`.
String questionRef(String id) => '[Q-${id.length > 8 ? id.substring(0, 8) : id}]';

const _customFmtId = '{D5CDD505-2E9C-101B-9397-08002B2CF9AE}';

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    // XML 1.0'da geçersiz denetim karakterleri atılır
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

String _d2(int n) => n.toString().padLeft(2, '0');
String _date(DateTime d) => '${_d2(d.day)}.${_d2(d.month)}.${d.year}';

/// PNG ya da JPEG ölçüleri (genişlik, yükseklik); tanınmazsa null.
(int, int)? imageSize(Uint8List b) {
  if (b.length >= 24 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
    final v = ByteData.sublistView(b);
    return (v.getUint32(16), v.getUint32(20));
  }
  if (b.length >= 4 && b[0] == 0xFF && b[1] == 0xD8) {
    var i = 2;
    while (i + 9 < b.length) {
      if (b[i] != 0xFF) return null;
      final marker = b[i + 1];
      final len = (b[i + 2] << 8) | b[i + 3];
      // SOF0..SOF15 (DHT C4, JPG C8, DAC CC hariç)
      if (marker >= 0xC0 && marker <= 0xCF && marker != 0xC4 && marker != 0xC8 && marker != 0xCC) {
        final h = (b[i + 5] << 8) | b[i + 6];
        final w = (b[i + 7] << 8) | b[i + 8];
        return (w, h);
      }
      i += 2 + len;
    }
  }
  return null;
}

class _Body {
  final b = StringBuffer();
  var _sdtId = 1;

  String _run(String text, {bool bold = false, bool italic = false, String? color, int? size}) {
    final pr = StringBuffer();
    if (bold) pr.write('<w:b/>');
    if (italic) pr.write('<w:i/>');
    if (color != null) pr.write('<w:color w:val="$color"/>');
    if (size != null) pr.write('<w:sz w:val="$size"/><w:szCs w:val="$size"/>');
    final rPr = pr.isEmpty ? '' : '<w:rPr>$pr</w:rPr>';
    // satır sonları <w:br/> olur
    final parts = text.split('\n');
    final t = [for (final p in parts) '<w:t xml:space="preserve">${_esc(p)}</w:t>'].join('<w:br/>');
    return '<w:r>$rPr$t</w:r>';
  }

  void p(List<String> runs, {String? style, bool keepNext = false, int? spaceAfter}) {
    final pr = StringBuffer();
    if (style != null) pr.write('<w:pStyle w:val="$style"/>');
    if (keepNext) pr.write('<w:keepNext/>');
    if (spaceAfter != null) pr.write('<w:spacing w:after="$spaceAfter"/>');
    b.write('<w:p>${pr.isEmpty ? '' : '<w:pPr>$pr</w:pPr>'}${runs.join()}</w:p>');
  }

  void text(String s, {String? style, bool bold = false, bool italic = false, String? color, int? size}) =>
      p([_run(s, bold: bold, italic: italic, color: color, size: size)], style: style);

  void table(List<(String, String)> rows) {
    const border = '<w:top w:val="single" w:sz="4" w:color="D1D5DB"/><w:left w:val="single" w:sz="4" w:color="D1D5DB"/>'
        '<w:bottom w:val="single" w:sz="4" w:color="D1D5DB"/><w:right w:val="single" w:sz="4" w:color="D1D5DB"/>'
        '<w:insideH w:val="single" w:sz="4" w:color="D1D5DB"/><w:insideV w:val="single" w:sz="4" w:color="D1D5DB"/>';
    b.write('<w:tbl><w:tblPr><w:tblW w:w="5000" w:type="pct"/><w:tblBorders>$border</w:tblBorders></w:tblPr>'
        '<w:tblGrid><w:gridCol w:w="2800"/><w:gridCol w:w="6800"/></w:tblGrid>');
    for (final (k, v) in rows) {
      b.write('<w:tr><w:tc><w:tcPr><w:tcW w:w="2800" w:type="dxa"/><w:shd w:val="clear" w:color="auto" w:fill="F3F4F6"/>'
          '</w:tcPr><w:p>${_run(k, bold: true)}</w:p></w:tc>'
          '<w:tc><w:tcPr><w:tcW w:w="6800" w:type="dxa"/></w:tcPr><w:p>${_run(v)}</w:p></w:tc></w:tr>');
    }
    b.write('</w:tbl>');
  }

  /// Cevap alanı: çerçeveli, içerik denetimli paragraf (başta yalnız yer tutucu).
  void answerBox(String tag, String alias, String placeholder) {
    const bdr = '<w:pBdr><w:top w:val="single" w:sz="6" w:space="4" w:color="2563EB"/>'
        '<w:left w:val="single" w:sz="6" w:space="4" w:color="2563EB"/>'
        '<w:bottom w:val="single" w:sz="6" w:space="4" w:color="2563EB"/>'
        '<w:right w:val="single" w:sz="6" w:space="4" w:color="2563EB"/></w:pBdr>';
    b.write('<w:sdt><w:sdtPr><w:alias w:val="${_esc(alias)}"/><w:tag w:val="${_esc(tag)}"/>'
        '<w:id w:val="${_sdtId++}"/><w:showingPlcHdr/></w:sdtPr><w:sdtContent>'
        '<w:p><w:pPr>$bdr<w:shd w:val="clear" w:color="auto" w:fill="F8FAFF"/><w:spacing w:after="240"/></w:pPr>'
        '${_run(placeholder, color: '9CA3AF')}</w:p></w:sdtContent></w:sdt>');
  }
}

String _hint(FormQuestion q, WordLabels l) => switch (q.type) {
      AnswerType.yesNo => l.yesNo,
      AnswerType.number => [l.numberHint, if (q.unit.isNotEmpty) '${l.unit}: ${q.unit}'].join(' · '),
      AnswerType.date => l.dateHint,
      AnswerType.singleChoice => '${l.chooseOne}:\n${[for (final o in q.options) '☐ ${o.label}'].join('\n')}',
      AnswerType.multiChoice => '${l.chooseMany}:\n${[for (final o in q.options) '☐ ${o.label}'].join('\n')}',
      AnswerType.shortText || AnswerType.longText => '',
    };

void _question(_Body body, int no, FormQuestion q, WordLabels l, {required bool extra}) {
  body.p([
    body._run('$no. ${q.title}', bold: true),
    if (q.required) body._run(' (${l.required})', color: 'DC2626', size: 18),
    body._run('  ${questionRef(q.id)}', color: '6B7280', size: 16),
  ], keepNext: true, spaceAfter: 40);
  if (q.description.isNotEmpty) body.p([body._run(q.description, italic: true, color: '4B5563')], keepNext: true, spaceAfter: 40);
  final hint = _hint(q, l);
  if (hint.isNotEmpty) body.p([body._run(hint, color: '4B5563', size: 20)], keepNext: true, spaceAfter: 60);
  body.answerBox('${extra ? 'ct:x:' : 'ct:q:'}${q.id}', questionRef(q.id).replaceAll(RegExp(r'[\[\]]'), ''), l.placeholder);
}

String _logoRun((int, int) size) {
  const h = 540000; // 1,5 sm
  final w = (h * size.$1 / size.$2).round().clamp(1, 3600000);
  return '<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="$w" cy="$h"/>'
      '<wp:docPr id="1" name="Logo"/><wp:cNvGraphicFramePr><a:graphicFrameLocks noChangeAspect="1"/></wp:cNvGraphicFramePr>'
      '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:pic>'
      '<pic:nvPicPr><pic:cNvPr id="0" name="logo"/><pic:cNvPicPr/></pic:nvPicPr>'
      '<pic:blipFill><a:blip r:embed="rIdLogo"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
      '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="$w" cy="$h"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr>'
      '</pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r>';
}

String _documentXml(QuestionnaireDocData d, (int, int)? logoSize) {
  final l = d.labels;
  final body = _Body();
  final c = d.company;
  if (logoSize != null) body.p([_logoRun(logoSize)]);
  if (c.name.isNotEmpty) body.text(c.name, bold: true, size: 28);
  final contact = [c.address, c.phone, c.email, c.website].where((x) => x.isNotEmpty).join(' · ');
  if (contact.isNotEmpty) body.text(contact, color: '6B7280', size: 18);
  body.text(l.title, style: 'Title');
  body.table([
    (l.project, d.projectName),
    if (d.refNo.isNotEmpty) (l.refNo, d.refNo),
    (l.line, d.lineName),
    (l.supplier, [d.supplierName, d.supplierNameZh].where((x) => x.isNotEmpty).join(' / ')),
    (l.version, '${d.version.no}'),
    (l.date, _date(d.date)),
  ]);
  body.text('');
  body.text(l.intro, italic: true, color: '4B5563');

  final qs = d.version.questions;
  final grouped = qs.any((q) => q.groupName.isNotEmpty);
  String? group;
  var no = 0;
  for (final q in qs) {
    if (grouped && q.groupName != group) {
      group = q.groupName;
      body.text(group.isEmpty ? l.noGroup : group, style: 'Heading1');
    }
    _question(body, ++no, q, l, extra: false);
  }
  if (d.extras.isNotEmpty) {
    body.text(l.extras, style: 'Heading1');
    for (final q in d.extras) {
      _question(body, ++no, q, l, extra: true);
    }
  }
  const sect = '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
      '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="709" w:footer="709" w:gutter="0"/></w:sectPr>';
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
      'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
      'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
      'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
      '<w:body>${body.b}$sect</w:body></w:document>';
}

const _styles = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
    '<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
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

String _custom(Map<String, String> props) {
  var pid = 2;
  final items = [
    for (final e in props.entries)
      '<property fmtid="$_customFmtId" pid="${pid++}" name="${_esc(e.key)}"><vt:lpwstr>${_esc(e.value)}</vt:lpwstr></property>',
  ].join();
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/custom-properties" '
      'xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes">$items</Properties>';
}

Uint8List buildQuestionnaireDocx(QuestionnaireDocData d) {
  final logo = d.logo;
  final size = logo == null ? null : imageSize(logo);
  final logoExt = size == null ? null : (logo![0] == 0x89 ? 'png' : 'jpeg');
  final created = d.date.toUtc().toIso8601String().split('.').first;

  final files = <String, String>{
    '[Content_Types].xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Default Extension="png" ContentType="image/png"/><Default Extension="jpeg" ContentType="image/jpeg"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
        '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>'
        '<Override PartName="/docProps/custom.xml" ContentType="application/vnd.openxmlformats-officedocument.custom-properties+xml"/>'
        '</Types>',
    '_rels/.rels': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>'
        '<Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/custom-properties" Target="docProps/custom.xml"/>'
        '</Relationships>',
    'word/_rels/document.xml.rels': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        '${logoExt == null ? '' : '<Relationship Id="rIdLogo" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/logo.$logoExt"/>'}'
        '</Relationships>',
    'word/document.xml': _documentXml(d, size),
    'word/styles.xml': _styles,
    'docProps/core.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
        'xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" '
        'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
        '<dc:title>${_esc('${d.labels.title} — ${d.lineName} — ${d.supplierName}')}</dc:title>'
        '<dc:creator>${_esc(d.company.name)}</dc:creator>'
        '<dcterms:created xsi:type="dcterms:W3CDTF">${created}Z</dcterms:created></cp:coreProperties>',
    'docProps/app.xml': '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties">'
        '<Application>China Travel</Application></Properties>',
    'docProps/custom.xml': _custom({
      'ct.schema': '1',
      // üpjünçisiz nusga: firma kimliği yok, cevap herhangi bir adaya alınabilir
      'ct.kind': d.supplierId.isEmpty ? 'template' : 'questionnaire',
      'ct.projectId': d.projectId,
      'ct.lineId': d.lineId,
      if (d.supplierId.isNotEmpty) 'ct.supplierId': d.supplierId,
      'ct.version': '${d.version.no}',
      if (d.issueId.isNotEmpty) 'ct.issueId': d.issueId,
    }),
  };
  final archive = Archive();
  for (final e in files.entries) {
    final bytes = utf8.encode(e.value);
    archive.addFile(ArchiveFile(e.key, bytes.length, bytes));
  }
  if (logoExt != null) archive.addFile(ArchiveFile('word/media/logo.$logoExt', logo!.length, logo));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// Belgenin `ct.*` özel özellikleri; okunamazsa boş.
Map<String, String> readQuestionnaireProps(Uint8List docx) {
  try {
    final f = ZipDecoder().decodeBytes(docx).findFile('docProps/custom.xml');
    if (f == null) return const {};
    final x = XmlDocument.parse(utf8.decode(f.content as List<int>));
    return {
      for (final p in x.findAllElements('property'))
        if (p.getAttribute('name') case final n? when n.startsWith('ct.')) n: p.innerText,
    };
  } catch (_) {
    return const {};
  }
}
