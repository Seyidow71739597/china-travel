/// Belge türü (Faýllar filtresi ve ikon).
enum DocKind { pdf, word, excel, powerpoint }

/// Seçilebilen uzantılar.
const kDocExtensions = ['pdf', 'docx', 'xlsx', 'pptx'];

DocKind? docKindOf(String ext) => switch (ext.toLowerCase()) {
      'pdf' => DocKind.pdf,
      'docx' => DocKind.word,
      'xlsx' => DocKind.excel,
      'pptx' => DocKind.powerpoint,
      _ => null,
    };

/// Bir yere eklenmiş belge; dosyanın kopyası uygulama klasöründe [path].
class Attachment {
  const Attachment({
    required this.id,
    required this.placeId,
    required this.name,
    required this.ext,
    required this.size,
    required this.addedAt,
    required this.path,
  });

  final String id;
  final String placeId;
  final String name;
  final String ext;
  final int size;
  final DateTime addedAt;
  final String path;

  DocKind get kind => docKindOf(ext) ?? DocKind.pdf;

  Map<String, dynamic> toJson() => {
        'id': id,
        'placeId': placeId,
        'name': name,
        'ext': ext,
        'size': size,
        'addedAt': addedAt.toIso8601String(),
        'path': path,
      };

  factory Attachment.fromJson(Map<String, dynamic> j) => Attachment(
        id: j['id'] as String,
        placeId: j['placeId'] as String,
        name: j['name'] as String,
        ext: j['ext'] as String,
        size: (j['size'] as num).toInt(),
        addedAt: DateTime.parse(j['addedAt'] as String),
        path: j['path'] as String,
      );
}
