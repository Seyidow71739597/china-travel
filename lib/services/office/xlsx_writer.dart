import 'dart:typed_data';

import 'ooxml.dart';

/// Bir iş sayfası: satırlar (num → sayı hücresi, String → metin, null → boş).
/// İlk [headerRows] satır kalın ve gölgeli; [boldRows] ayrıca kalın satır indeksleri.
class XlsxSheet {
  const XlsxSheet({
    required this.name,
    required this.rows,
    this.headerRows = 0,
    this.boldRows = const {},
    this.colWidths = const [],
  });
  final String name;
  final List<List<Object?>> rows;
  final int headerRows;
  final Set<int> boldRows;
  final List<double> colWidths;
}

String _col(int i) {
  var n = i + 1;
  final b = StringBuffer();
  while (n > 0) {
    final r = (n - 1) % 26;
    b.write(String.fromCharCode(65 + r));
    n = (n - 1) ~/ 26;
  }
  return b.toString().split('').reversed.join();
}

/// Excel sayfa adı: yasak karakterler «_», en çok 31, benzersiz.
List<String> _sheetNames(List<String> raw) {
  final used = <String>{};
  return [
    for (final r in raw)
      () {
        var base = r.replaceAll(RegExp(r'[\[\]:*?/\\]'), '_').trim();
        if (base.isEmpty) base = 'Sheet';
        if (base.length > 31) base = base.substring(0, 31);
        var name = base;
        for (var i = 2; used.contains(name.toLowerCase()); i++) {
          final suffix = ' ($i)';
          name = '${base.length + suffix.length > 31 ? base.substring(0, 31 - suffix.length) : base}$suffix';
        }
        used.add(name.toLowerCase());
        return name;
      }(),
  ];
}

String _num(num v) => v is int || v == v.roundToDouble() && v.abs() < 1e15 ? v.toInt().toString() : v.toString();

String _sheetXml(XlsxSheet s) {
  final b = StringBuffer('$xmlHead<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
  if (s.headerRows > 0) {
    b.write(
        '<sheetViews><sheetView workbookViewId="0"><pane ySplit="${s.headerRows}" topLeftCell="A${s.headerRows + 1}" '
        'activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>');
  }
  if (s.colWidths.isNotEmpty) {
    b.write('<cols>');
    for (final (i, w) in s.colWidths.indexed) {
      b.write('<col min="${i + 1}" max="${i + 1}" width="$w" customWidth="1"/>');
    }
    b.write('</cols>');
  }
  b.write('<sheetData>');
  for (final (r, row) in s.rows.indexed) {
    final style = r < s.headerRows ? 1 : (s.boldRows.contains(r) ? 2 : 0);
    b.write('<row r="${r + 1}">');
    for (final (c, v) in row.indexed) {
      if (v == null || (v is String && v.isEmpty)) continue;
      final ref = '${_col(c)}${r + 1}';
      final st = style == 0 ? (v is String ? ' s="3"' : '') : ' s="$style"';
      if (v is num && v.isFinite) {
        b.write('<c r="$ref"$st><v>${_num(v)}</v></c>');
      } else {
        b.write('<c r="$ref"$st t="inlineStr"><is><t xml:space="preserve">${xmlEsc('$v')}</t></is></c>');
      }
    }
    b.write('</row>');
  }
  b.write('</sheetData></worksheet>');
  return b.toString();
}

// 0 normal, 1 sözbaşy (kalın, gölge, kenar), 2 kalın, 3 metin (sarýan)
const _styles = '$xmlHead<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
    '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
    '<fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>'
    '<fill><patternFill patternType="solid"><fgColor rgb="FFDBEAFE"/><bgColor indexed="64"/></patternFill></fill></fills>'
    '<borders count="2"><border><left/><right/><top/><bottom/><diagonal/></border>'
    '<border><left style="thin"><color rgb="FF9CA3AF"/></left><right style="thin"><color rgb="FF9CA3AF"/></right>'
    '<top style="thin"><color rgb="FF9CA3AF"/></top><bottom style="thin"><color rgb="FF9CA3AF"/></bottom><diagonal/></border></borders>'
    '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
    '<cellXfs count="4"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
    '<xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1">'
    '<alignment vertical="top" wrapText="1"/></xf>'
    '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
    '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" applyAlignment="1"><alignment vertical="top" wrapText="1"/></xf>'
    '</cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>';

/// Excel çalışma kitabı (elle OOXML; paket gerekmez).
Uint8List buildXlsx(List<XlsxSheet> sheets, {String title = '', String creator = '', DateTime? created}) {
  final names = _sheetNames([for (final s in sheets) s.name]);
  final n = sheets.length;
  return zipPackage({
    '[Content_Types].xml': '$xmlHead<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '${[
      for (var i = 1; i <= n; i++)
        '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
    ].join()}'
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>'
        '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>'
        '</Types>',
    '_rels/.rels': '$xmlHead<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>'
        '</Relationships>',
    'xl/workbook.xml': '$xmlHead<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>'
        '${[
      for (var i = 0; i < n; i++) '<sheet name="${xmlEsc(names[i])}" sheetId="${i + 1}" r:id="rId${i + 1}"/>'
    ].join()}'
        '</sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '$xmlHead<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '${[
      for (var i = 1; i <= n; i++)
        '<Relationship Id="rId$i" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet$i.xml"/>'
    ].join()}'
            '<Relationship Id="rId${n + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
            '</Relationships>',
    'xl/styles.xml': _styles,
    for (var i = 0; i < n; i++) 'xl/worksheets/sheet${i + 1}.xml': _sheetXml(sheets[i]),
    'docProps/core.xml': coreXml(title: title, creator: creator, created: created ?? DateTime(2026)),
    'docProps/app.xml': appXml,
  });
}
