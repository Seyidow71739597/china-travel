import 'attachment.dart';

export 'attachment.dart' show DocKind, docKindOf, kDocExtensions;

/// Atanmamış belgelerin kategorisi (silinen kategorinin belgeleri de buraya geçer).
const kOtherCategory = 'other';

/// Kütüphanedeki belge; dosyanın tek kopyası uygulama klasöründe [path].
/// Yerlere bağlantı ayrı tutulur ([DocLink]); belge hiçbir yere bağlı olmak zorunda değil.
class LibraryDoc {
  LibraryDoc({
    required this.id,
    required this.title,
    required this.originalFileName,
    required this.path,
    required this.ext,
    required this.size,
    required this.createdAt,
    this.categoryId = kOtherCategory,
    this.description = '',
    this.tags = const [],
    this.favorite = false,
    DateTime? updatedAt,
    this.lastOpenedAt,
    this.lastPosition,
    this.thumbPath,
  }) : updatedAt = updatedAt ?? createdAt;

  final String id;
  final String title;
  final String originalFileName;
  final String path;
  final String ext;
  final int size;
  final String categoryId;
  final String description;
  final List<String> tags;
  final bool favorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Okuma geçmişi: son açılış ve son sayfa/slayt (0'dan).
  final DateTime? lastOpenedAt;
  final int? lastPosition;

  /// Cihazda saklanan kapak resmi (yoksa tür ikonu gösterilir).
  final String? thumbPath;

  DocKind get kind => docKindOf(ext) ?? DocKind.pdf;

  String get mimeType => switch (kind) {
        DocKind.pdf => 'application/pdf',
        DocKind.word => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        DocKind.excel => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        DocKind.powerpoint => 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      };

  LibraryDoc copyWith({
    String? title,
    String? categoryId,
    String? description,
    List<String>? tags,
    bool? favorite,
    DateTime? updatedAt,
    DateTime? lastOpenedAt,
    int? lastPosition,
    String? thumbPath,
  }) =>
      LibraryDoc(
        id: id,
        title: title ?? this.title,
        originalFileName: originalFileName,
        path: path,
        ext: ext,
        size: size,
        createdAt: createdAt,
        categoryId: categoryId ?? this.categoryId,
        description: description ?? this.description,
        tags: tags ?? this.tags,
        favorite: favorite ?? this.favorite,
        updatedAt: updatedAt ?? this.updatedAt,
        lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
        lastPosition: lastPosition ?? this.lastPosition,
        thumbPath: thumbPath ?? this.thumbPath,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'originalFileName': originalFileName,
        'path': path,
        'ext': ext,
        'size': size,
        'categoryId': categoryId,
        'description': description,
        'tags': tags,
        'favorite': favorite,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        if (lastOpenedAt != null) 'lastOpenedAt': lastOpenedAt!.toIso8601String(),
        if (lastPosition != null) 'lastPosition': lastPosition,
        if (thumbPath != null) 'thumbPath': thumbPath,
      };

  factory LibraryDoc.fromJson(Map<String, dynamic> j) => LibraryDoc(
        id: j['id'] as String,
        title: j['title'] as String,
        originalFileName: j['originalFileName'] as String,
        path: j['path'] as String,
        ext: j['ext'] as String,
        size: (j['size'] as num).toInt(),
        categoryId: j['categoryId'] as String? ?? kOtherCategory,
        description: j['description'] as String? ?? '',
        tags: [for (final t in j['tags'] as List? ?? const []) t as String],
        favorite: j['favorite'] as bool? ?? false,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: j['updatedAt'] == null ? null : DateTime.parse(j['updatedAt'] as String),
        lastOpenedAt: j['lastOpenedAt'] == null ? null : DateTime.parse(j['lastOpenedAt'] as String),
        lastPosition: (j['lastPosition'] as num?)?.toInt(),
        thumbPath: j['thumbPath'] as String?,
      );
}

/// İçerik kategorisi. Hazır olanların adı ARB'den gelir ([nameTk]/[nameRu] boş).
class DocCategory {
  const DocCategory({
    required this.id,
    this.nameTk = '',
    this.nameRu = '',
    this.isCustom = false,
    this.createdAt,
  });

  final String id;
  final String nameTk;
  final String nameRu;
  final bool isCustom;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameTk': nameTk,
        'nameRu': nameRu,
        'isCustom': isCustom,
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      };

  factory DocCategory.fromJson(Map<String, dynamic> j) => DocCategory(
        id: j['id'] as String,
        nameTk: j['nameTk'] as String? ?? '',
        nameRu: j['nameRu'] as String? ?? '',
        isCustom: j['isCustom'] as bool? ?? true,
        createdAt: j['createdAt'] == null ? null : DateTime.parse(j['createdAt'] as String),
      );
}

const kBuiltInCategories = [
  DocCategory(id: 'company'),
  DocCategory(id: 'catalog'),
  DocCategory(id: 'prices'),
  DocCategory(id: 'contracts'),
  DocCategory(id: 'technical'),
  DocCategory(id: 'financial'),
  DocCategory(id: 'travel'),
  DocCategory(id: kOtherCategory),
];

/// Belge ↔ yer bağlantısı (çoka-çok). Silinmesi belgeyi silmez.
class DocLink {
  const DocLink({required this.id, required this.documentId, required this.locationId, required this.createdAt});

  final String id;
  final String documentId;
  final String locationId;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'documentId': documentId,
        'locationId': locationId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory DocLink.fromJson(Map<String, dynamic> j) => DocLink(
        id: j['id'] as String,
        documentId: j['documentId'] as String,
        locationId: j['locationId'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

/// Eski Faýllar belgesi → kütüphane belgesi + yer bağlantısı (kimlik ve dosya korunur).
(LibraryDoc, DocLink) migrateAttachment(Attachment a, {required String linkId}) {
  final dot = a.name.lastIndexOf('.');
  final title = dot > 0 ? a.name.substring(0, dot) : a.name;
  return (
    LibraryDoc(
      id: a.id,
      title: title,
      originalFileName: a.name,
      path: a.path,
      ext: a.ext,
      size: a.size,
      createdAt: a.addedAt,
    ),
    DocLink(id: linkId, documentId: a.id, locationId: a.placeId, createdAt: a.addedAt),
  );
}
