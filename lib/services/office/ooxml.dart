import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// XML metni; XML 1.0'da geçersiz denetim karakterleri atılır.
String xmlEsc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '');

const xmlHead = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';

/// Metin parçaları ve ikili dosyalar tek ZIP (OOXML paketi).
Uint8List zipPackage(Map<String, String> texts, [Map<String, Uint8List> binaries = const {}]) {
  final archive = Archive();
  for (final e in texts.entries) {
    final bytes = utf8.encode(e.value);
    archive.addFile(ArchiveFile(e.key, bytes.length, bytes));
  }
  for (final e in binaries.entries) {
    archive.addFile(ArchiveFile(e.key, e.value.length, e.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// Belge oluşturma zamanı (core.xml için, saniye hassasiyetinde UTC).
String w3cNow(DateTime d) => '${d.toUtc().toIso8601String().split('.').first}Z';

String coreXml({required String title, required String creator, required DateTime created}) =>
    '$xmlHead<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" '
    'xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" '
    'xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
    '<dc:title>${xmlEsc(title)}</dc:title><dc:creator>${xmlEsc(creator)}</dc:creator>'
    '<dcterms:created xsi:type="dcterms:W3CDTF">${w3cNow(created)}</dcterms:created></cp:coreProperties>';

const appXml = '$xmlHead<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties">'
    '<Application>China Travel</Application></Properties>';
