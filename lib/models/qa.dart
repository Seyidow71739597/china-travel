/// İş ziyaretleri için soru-cevap modeli. Sorular her zaman kullanıcının yazdığı ya da
/// seçtiği sorulardır; uygulama kategoriye göre soru üretmez.
library;

enum AnswerType { yesNo, shortText, longText, number, singleChoice, multiChoice, date }

enum QuestionPriority { none, low, medium, high }

enum VisitStatus { planned, inProgress, completed, cancelled }

enum YesNo { yes, no, notApplicable }

enum AnswerStatus { unanswered, answered, notApplicable }

/// Kullanıcının kararı (kabul ölçütlü soruda): işaretsiz, ✓ kabul, ✗ kabul değil.
enum Verdict { none, accept, reject }

/// Foto ve wideo dosyası [AnswerAttachment.photoPath] yolunda; belge Kitaphana'dan kimlikle.
enum AttachmentKind { photo, document, video }

/// Hazır birimler; kullanıcı başka bir birim de yazabilir.
const kNumberUnits = ['USD', 'CNY', 'TMT', 'KG', 'PCS', 'Days', 'Meters'];

T _enum<T extends Enum>(List<T> values, Object? name, T fallback) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}

DateTime? _date(Object? s) => s is String ? DateTime.tryParse(s) : null;

final _epoch = DateTime.fromMillisecondsSinceEpoch(0);

String _str(Object? s) => s is String ? s : '';

List<String> _strs(Object? l) => [
      for (final e in l is List ? l : const [])
        if (e is String) e
    ];

List<T> _list<T>(Object? l, T Function(Map<String, dynamic>) f) => [
      for (final e in l is List ? l : const [])
        if (e is Map<String, dynamic>) f(e)
    ];

class ChoiceOption {
  const ChoiceOption(this.id, this.label);
  final String id;
  final String label;

  Map<String, dynamic> toJson() => {'id': id, 'label': label};
  factory ChoiceOption.fromJson(Map<String, dynamic> j) => ChoiceOption(_str(j['id']), _str(j['label']));
}

/// Soru kütüphanesindeki soru. [inLibrary] false ise yalnızca bir yere özel soru;
/// silinince [active] false olur (eski ziyaretler anlık görüntüyü tutar).
class QuestionTemplate {
  const QuestionTemplate({
    required this.id,
    required this.title,
    required this.type,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.options = const [],
    this.groupId,
    this.tags = const [],
    this.priority = QuestionPriority.none,
    this.required = false,
    this.active = true,
    this.inLibrary = true,
    this.order = 0,
    this.lastUsedAt,
    this.unit = '',
    this.reject = '',
    this.accept = '',
  });

  final String id;
  final String title;
  final String description;
  final AnswerType type;
  final List<ChoiceOption> options;
  final String? groupId;
  final List<String> tags;
  final QuestionPriority priority;
  final bool required;
  final bool active;
  final bool inLibrary;
  final int order;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastUsedAt;

  /// Sayı sorusunun birimi (ör. «t/aý»); başka türlerde boş.
  final String unit;

  /// Kabul ölçütleri: ✗ kabul edilmeyen ve ✓ kabul edilen cevap; ikisi de boşsa ölçütsüz.
  final String reject;
  final String accept;

  bool get hasCriteria => reject.isNotEmpty || accept.isNotEmpty;

  QuestionTemplate copyWith({
    String? id,
    String? title,
    String? description,
    AnswerType? type,
    List<ChoiceOption>? options,
    String? Function()? groupId,
    List<String>? tags,
    QuestionPriority? priority,
    bool? required,
    bool? active,
    bool? inLibrary,
    int? order,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastUsedAt,
    String? unit,
    String? reject,
    String? accept,
  }) =>
      QuestionTemplate(
        id: id ?? this.id,
        title: title ?? this.title,
        description: description ?? this.description,
        type: type ?? this.type,
        options: options ?? this.options,
        groupId: groupId != null ? groupId() : this.groupId,
        tags: tags ?? this.tags,
        priority: priority ?? this.priority,
        required: required ?? this.required,
        active: active ?? this.active,
        inLibrary: inLibrary ?? this.inLibrary,
        order: order ?? this.order,
        createdAt: createdAt ?? this.createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        lastUsedAt: lastUsedAt ?? this.lastUsedAt,
        unit: unit ?? this.unit,
        reject: reject ?? this.reject,
        accept: accept ?? this.accept,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'type': type.name,
        'options': [for (final o in options) o.toJson()],
        'groupId': groupId,
        'tags': tags,
        'priority': priority.name,
        'required': required,
        'active': active,
        'inLibrary': inLibrary,
        'order': order,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'lastUsedAt': lastUsedAt?.toIso8601String(),
        'unit': unit,
        'reject': reject,
        'accept': accept,
      };

  factory QuestionTemplate.fromJson(Map<String, dynamic> j) {
    final created = _date(j['createdAt']) ?? _epoch;
    return QuestionTemplate(
      id: _str(j['id']),
      title: _str(j['title']),
      description: _str(j['description']),
      type: _enum(AnswerType.values, j['type'], AnswerType.shortText),
      options: _list(j['options'], ChoiceOption.fromJson),
      groupId: j['groupId'] as String?,
      tags: _strs(j['tags']),
      priority: _enum(QuestionPriority.values, j['priority'], QuestionPriority.none),
      required: j['required'] == true,
      active: j['active'] != false,
      inLibrary: j['inLibrary'] != false,
      order: (j['order'] as num?)?.toInt() ?? 0,
      createdAt: created,
      updatedAt: _date(j['updatedAt']) ?? created,
      lastUsedAt: _date(j['lastUsedAt']),
      unit: _str(j['unit']),
      reject: _str(j['reject']),
      accept: _str(j['accept']),
    );
  }
}

/// Kullanıcının oluşturduğu soru grubu (hazır grup yok).
class QuestionGroup {
  const QuestionGroup({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
  });

  final String id;
  final String name;
  final String description;
  final DateTime createdAt;
  final DateTime updatedAt;

  QuestionGroup copyWith({String? name, String? description, DateTime? updatedAt}) => QuestionGroup(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory QuestionGroup.fromJson(Map<String, dynamic> j) {
    final created = _date(j['createdAt']) ?? _epoch;
    return QuestionGroup(
      id: _str(j['id']),
      name: _str(j['name']),
      description: _str(j['description']),
      createdAt: created,
      updatedAt: _date(j['updatedAt']) ?? created,
    );
  }
}

/// Bir yere atanmış soru (yalnızca bağlantı; soru metni şablonda).
class LocationQuestion {
  const LocationQuestion({required this.id, required this.locationId, required this.templateId, this.order = 0});
  final String id;
  final String locationId;
  final String templateId;
  final int order;

  LocationQuestion copyWith({String? templateId, int? order}) => LocationQuestion(
      id: id, locationId: locationId, templateId: templateId ?? this.templateId, order: order ?? this.order);

  Map<String, dynamic> toJson() => {'id': id, 'locationId': locationId, 'templateId': templateId, 'order': order};

  factory LocationQuestion.fromJson(Map<String, dynamic> j) => LocationQuestion(
        id: _str(j['id']),
        locationId: _str(j['locationId']),
        templateId: _str(j['templateId']),
        order: (j['order'] as num?)?.toInt() ?? 0,
      );
}

/// Cevabın değeri; türü sorunun türüne göre.
sealed class AnswerValue {
  const AnswerValue();
  Map<String, dynamic> toJson();

  /// Bilinmeyen ya da bozuk değer için null.
  static AnswerValue? fromJson(Object? j) {
    if (j is! Map) return null;
    final v = j['v'];
    try {
      return switch (j['t']) {
        'yesNo' => YesNoValue(_enum(YesNo.values, v, YesNo.no)),
        'text' => TextValue(v as String),
        'number' => NumberValue((v as num).toDouble(), _str(j['unit'])),
        'choice' => ChoiceValue(v as String),
        'multi' => MultiChoiceValue(_strs(v)),
        'date' => DateValue(DateTime.parse(v as String)),
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }
}

class YesNoValue extends AnswerValue {
  const YesNoValue(this.value);
  final YesNo value;
  @override
  Map<String, dynamic> toJson() => {'t': 'yesNo', 'v': value.name};
  @override
  bool operator ==(Object other) => other is YesNoValue && other.value == value;
  @override
  int get hashCode => value.hashCode;
}

class TextValue extends AnswerValue {
  const TextValue(this.text);
  final String text;
  @override
  Map<String, dynamic> toJson() => {'t': 'text', 'v': text};
  @override
  bool operator ==(Object other) => other is TextValue && other.text == text;
  @override
  int get hashCode => text.hashCode;
}

class NumberValue extends AnswerValue {
  const NumberValue(this.value, [this.unit = '']);
  final double value;
  final String unit;
  @override
  Map<String, dynamic> toJson() => {'t': 'number', 'v': value, 'unit': unit};
  @override
  bool operator ==(Object other) => other is NumberValue && other.value == value && other.unit == unit;
  @override
  int get hashCode => Object.hash(value, unit);
}

class ChoiceValue extends AnswerValue {
  const ChoiceValue(this.optionId);
  final String optionId;
  @override
  Map<String, dynamic> toJson() => {'t': 'choice', 'v': optionId};
  @override
  bool operator ==(Object other) => other is ChoiceValue && other.optionId == optionId;
  @override
  int get hashCode => optionId.hashCode;
}

class MultiChoiceValue extends AnswerValue {
  const MultiChoiceValue(this.optionIds);
  final List<String> optionIds;
  @override
  Map<String, dynamic> toJson() => {'t': 'multi', 'v': optionIds};
  @override
  bool operator ==(Object other) =>
      other is MultiChoiceValue &&
      other.optionIds.length == optionIds.length &&
      other.optionIds.every(optionIds.contains);
  @override
  int get hashCode => Object.hashAllUnordered(optionIds);
}

class DateValue extends AnswerValue {
  const DateValue(this.date);
  final DateTime date;
  @override
  Map<String, dynamic> toJson() => {'t': 'date', 'v': date.toIso8601String()};
  @override
  bool operator ==(Object other) => other is DateValue && other.date == date;
  @override
  int get hashCode => date.hashCode;
}

/// Cevaba eklenmiş fotoğraf (uygulama klasöründeki yol) ya da Kitaphana belgesi (yalnızca id).
class AnswerAttachment {
  const AnswerAttachment({
    required this.id,
    required this.kind,
    required this.createdAt,
    this.photoPath,
    this.documentId,
    this.caption = '',
    this.size = 0,
    this.durationMs,
  });

  final String id;
  final AttachmentKind kind;

  /// Foto ya da wideo dosyasynyň ýoly.
  final String? photoPath;
  final String? documentId;
  final String caption;
  final DateTime createdAt;

  /// Wideo: baýt we dowamlylyk (bilinmese null).
  final int size;
  final int? durationMs;

  bool get isMedia => (kind == AttachmentKind.photo || kind == AttachmentKind.video) && photoPath != null;

  AnswerAttachment copyWith({String? caption}) => AnswerAttachment(
        id: id,
        kind: kind,
        createdAt: createdAt,
        photoPath: photoPath,
        documentId: documentId,
        caption: caption ?? this.caption,
        size: size,
        durationMs: durationMs,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'photoPath': photoPath,
        'documentId': documentId,
        'caption': caption,
        'createdAt': createdAt.toIso8601String(),
        if (size > 0) 'size': size,
        if (durationMs != null) 'durationMs': durationMs,
      };

  factory AnswerAttachment.fromJson(Map<String, dynamic> j) => AnswerAttachment(
        id: _str(j['id']),
        kind: _enum(AttachmentKind.values, j['kind'], AttachmentKind.photo),
        photoPath: j['photoPath'] as String?,
        documentId: j['documentId'] as String?,
        caption: _str(j['caption']),
        createdAt: _date(j['createdAt']) ?? _epoch,
        size: (j['size'] as num?)?.toInt() ?? 0,
        durationMs: (j['durationMs'] as num?)?.toInt(),
      );
}

/// Bir ziyaretteki bir sorunun cevabı. Boş cevap «ýok» sayılmaz.
class QuestionAnswer {
  const QuestionAnswer({
    this.value,
    this.notApplicable = false,
    this.note = '',
    this.followUp = false,
    this.followUpDate,
    this.followUpNote = '',
    this.followUpDone = false,
    this.attachments = const [],
    this.updatedAt,
    this.verdict = Verdict.none,
  });

  final AnswerValue? value;

  /// ✓/✗ kararı; cevaptan ayrı (firmanın söylediği cevap, karar bizim).
  final Verdict verdict;
  final bool notApplicable;
  final String note;
  final bool followUp;
  final DateTime? followUpDate;
  final String followUpNote;
  final bool followUpDone;
  final List<AnswerAttachment> attachments;
  final DateTime? updatedAt;

  AnswerStatus get status {
    final v = value;
    if (notApplicable || (v is YesNoValue && v.value == YesNo.notApplicable)) return AnswerStatus.notApplicable;
    final empty = switch (v) {
      null => true,
      TextValue(:final text) => text.trim().isEmpty,
      MultiChoiceValue(:final optionIds) => optionIds.isEmpty,
      _ => false,
    };
    return empty && verdict == Verdict.none ? AnswerStatus.unanswered : AnswerStatus.answered;
  }

  /// [value] ve [followUpDate] null yapılabilsin diye işlev alır.
  QuestionAnswer copyWith({
    AnswerValue? Function()? value,
    bool? notApplicable,
    String? note,
    bool? followUp,
    DateTime? Function()? followUpDate,
    String? followUpNote,
    bool? followUpDone,
    List<AnswerAttachment>? attachments,
    DateTime? updatedAt,
    Verdict? verdict,
  }) =>
      QuestionAnswer(
        value: value != null ? value() : this.value,
        notApplicable: notApplicable ?? this.notApplicable,
        note: note ?? this.note,
        followUp: followUp ?? this.followUp,
        followUpDate: followUpDate != null ? followUpDate() : this.followUpDate,
        followUpNote: followUpNote ?? this.followUpNote,
        followUpDone: followUpDone ?? this.followUpDone,
        attachments: attachments ?? this.attachments,
        updatedAt: updatedAt ?? this.updatedAt,
        verdict: verdict ?? this.verdict,
      );

  Map<String, dynamic> toJson() => {
        'value': value?.toJson(),
        'notApplicable': notApplicable,
        'note': note,
        'followUp': followUp,
        'followUpDate': followUpDate?.toIso8601String(),
        'followUpNote': followUpNote,
        'followUpDone': followUpDone,
        'attachments': [for (final a in attachments) a.toJson()],
        'updatedAt': updatedAt?.toIso8601String(),
        if (verdict != Verdict.none) 'verdict': verdict.name,
      };

  factory QuestionAnswer.fromJson(Map<String, dynamic> j) => QuestionAnswer(
        value: AnswerValue.fromJson(j['value']),
        notApplicable: j['notApplicable'] == true,
        note: _str(j['note']),
        followUp: j['followUp'] == true,
        followUpDate: _date(j['followUpDate']),
        followUpNote: _str(j['followUpNote']),
        followUpDone: j['followUpDone'] == true,
        attachments: _list(j['attachments'], AnswerAttachment.fromJson),
        updatedAt: _date(j['updatedAt']),
        verdict: _enum(Verdict.values, j['verdict'], Verdict.none),
      );
}

/// Ziyaretteki soru: ziyaret başlarken şablonun kopyası. Şablon sonradan değişse de
/// eski ziyaret değişmez. [sourceId] karşılaştırma için şablonun id'si.
class VisitQuestion {
  const VisitQuestion({
    required this.id,
    required this.title,
    required this.type,
    this.sourceId,
    this.description = '',
    this.options = const [],
    this.priority = QuestionPriority.none,
    this.required = false,
    this.order = 0,
    this.answer = const QuestionAnswer(),
    this.reject = '',
    this.accept = '',
    this.formQuestionId,
  });

  factory VisitQuestion.snapshot(QuestionTemplate t, {required String id, required int order}) => VisitQuestion(
        id: id,
        sourceId: t.id,
        title: t.title,
        description: t.description,
        type: t.type,
        options: t.options,
        priority: t.priority,
        required: t.required,
        order: order,
        reject: t.reject,
        accept: t.accept,
      );

  final String id;
  final String? sourceId;
  final String title;
  final String description;
  final AnswerType type;
  final List<ChoiceOption> options;
  final QuestionPriority priority;
  final bool required;
  final int order;
  final QuestionAnswer answer;

  /// Şablondan kopyalanan kabul ölçütleri.
  final String reject;
  final String accept;

  bool get hasCriteria => reject.isNotEmpty || accept.isNotEmpty;

  /// Satyn alyş duşuşygynda: soragnamadaky soragyň id-si (jogap şoňa geçirilýär).
  final String? formQuestionId;

  VisitQuestion copyWith({QuestionAnswer? answer, bool? required, int? order}) => VisitQuestion(
        id: id,
        sourceId: sourceId,
        title: title,
        description: description,
        type: type,
        options: options,
        priority: priority,
        required: required ?? this.required,
        order: order ?? this.order,
        answer: answer ?? this.answer,
        reject: reject,
        accept: accept,
        formQuestionId: formQuestionId,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceId': sourceId,
        'title': title,
        'description': description,
        'type': type.name,
        'options': [for (final o in options) o.toJson()],
        'priority': priority.name,
        'required': required,
        'order': order,
        'answer': answer.toJson(),
        'reject': reject,
        'accept': accept,
        if (formQuestionId != null) 'fq': formQuestionId,
      };

  factory VisitQuestion.fromJson(Map<String, dynamic> j) => VisitQuestion(
        id: _str(j['id']),
        sourceId: j['sourceId'] as String?,
        title: _str(j['title']),
        description: _str(j['description']),
        type: _enum(AnswerType.values, j['type'], AnswerType.shortText),
        options: _list(j['options'], ChoiceOption.fromJson),
        priority: _enum(QuestionPriority.values, j['priority'], QuestionPriority.none),
        required: j['required'] == true,
        order: (j['order'] as num?)?.toInt() ?? 0,
        answer: j['answer'] is Map<String, dynamic>
            ? QuestionAnswer.fromJson(j['answer'] as Map<String, dynamic>)
            : const QuestionAnswer(),
        reject: _str(j['reject']),
        accept: _str(j['accept']),
        formQuestionId: j['fq'] as String?,
      );
}

/// Satyn alyş duşuşygynyň baglanyşygy: haýsy liniýa, üpjünçi we soragnama wersiýasy (diňe id).
class VisitLink {
  const VisitLink({required this.lineId, required this.supplierId, required this.versionNo});
  final String lineId;
  final String supplierId;
  final int versionNo;

  Map<String, dynamic> toJson() => {'lineId': lineId, 'supplierId': supplierId, 'versionNo': versionNo};

  static VisitLink? fromJson(Object? j) => j is Map<String, dynamic>
      ? VisitLink(
          lineId: _str(j['lineId']),
          supplierId: _str(j['supplierId']),
          versionNo: (j['versionNo'] as num?)?.toInt() ?? 0)
      : null;
}

class VisitProgress {
  const VisitProgress({
    required this.total,
    required this.answered,
    required this.notApplicable,
    required this.requiredLeft,
    required this.followUps,
    required this.photos,
    required this.documents,
    this.accepted = 0,
    this.rejected = 0,
  });

  final int total;
  final int answered;
  final int notApplicable;
  final int requiredLeft;

  /// Açık (tamamlanmamış) takip sayısı.
  final int followUps;
  final int photos;
  final int documents;

  /// ✓ ve ✗ işaretli soru sayısı.
  final int accepted;
  final int rejected;

  int get completed => answered + notApplicable;
  int get unanswered => total - completed;
  int get percent => total == 0 ? 0 : completed * 100 ~/ total;
}

/// Bir yere yapılan ziyaret. Yer silinse de ziyaret kalır ([locationName] o anki ad).
class Visit {
  const Visit({
    required this.id,
    required this.locationId,
    required this.locationName,
    required this.title,
    required this.plannedAt,
    required this.createdAt,
    required this.updatedAt,
    this.status = VisitStatus.planned,
    this.startedAt,
    this.endedAt,
    this.notes = '',
    this.questions = const [],
    this.proc,
  });

  final String id;
  final String locationId;
  final String locationName;
  final String title;
  final DateTime plannedAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final VisitStatus status;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<VisitQuestion> questions;

  /// Satyn alyş liniýasyndan başlanan duşuşyk; ýer ýa-da erkin duşuşykda null.
  final VisitLink? proc;

  VisitProgress get progress {
    var answered = 0, na = 0, reqLeft = 0, follow = 0, photos = 0, docs = 0, acc = 0, rej = 0;
    for (final q in questions) {
      final a = q.answer;
      switch (a.status) {
        case AnswerStatus.answered:
          answered++;
        case AnswerStatus.notApplicable:
          na++;
        case AnswerStatus.unanswered:
          if (q.required) reqLeft++;
      }
      if (a.verdict == Verdict.accept) acc++;
      if (a.verdict == Verdict.reject) rej++;
      if (a.followUp && !a.followUpDone) follow++;
      for (final x in a.attachments) {
        x.kind == AttachmentKind.photo ? photos++ : docs++;
      }
    }
    return VisitProgress(
      total: questions.length,
      answered: answered,
      notApplicable: na,
      requiredLeft: reqLeft,
      followUps: follow,
      photos: photos,
      documents: docs,
      accepted: acc,
      rejected: rej,
    );
  }

  Visit copyWith({
    String? locationName,
    String? title,
    DateTime? plannedAt,
    DateTime? Function()? startedAt,
    DateTime? Function()? endedAt,
    VisitStatus? status,
    String? notes,
    DateTime? updatedAt,
    List<VisitQuestion>? questions,
  }) =>
      Visit(
        id: id,
        locationId: locationId,
        locationName: locationName ?? this.locationName,
        title: title ?? this.title,
        plannedAt: plannedAt ?? this.plannedAt,
        startedAt: startedAt != null ? startedAt() : this.startedAt,
        endedAt: endedAt != null ? endedAt() : this.endedAt,
        status: status ?? this.status,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        questions: questions ?? this.questions,
        proc: proc,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'locationId': locationId,
        'locationName': locationName,
        'title': title,
        'plannedAt': plannedAt.toIso8601String(),
        'startedAt': startedAt?.toIso8601String(),
        'endedAt': endedAt?.toIso8601String(),
        'status': status.name,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'questions': [for (final q in questions) q.toJson()],
        if (proc != null) 'proc': proc!.toJson(),
      };

  factory Visit.fromJson(Map<String, dynamic> j) {
    final created = _date(j['createdAt']) ?? _epoch;
    return Visit(
      id: _str(j['id']),
      locationId: _str(j['locationId']),
      locationName: _str(j['locationName']),
      title: _str(j['title']),
      plannedAt: _date(j['plannedAt']) ?? created,
      startedAt: _date(j['startedAt']),
      endedAt: _date(j['endedAt']),
      status: _enum(VisitStatus.values, j['status'], VisitStatus.planned),
      notes: _str(j['notes']),
      createdAt: created,
      updatedAt: _date(j['updatedAt']) ?? created,
      questions: _list(j['questions'], VisitQuestion.fromJson),
      proc: VisitLink.fromJson(j['proc']),
    );
  }
}
