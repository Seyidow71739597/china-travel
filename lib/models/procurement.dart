/// Satın alma modülü (Satyn alyş): şirket profili, projeler, hatlar, tedarikçiler ve soru formları.
library;

import 'qa.dart';

enum ProjectStatus { draft, preparation, evaluation, comparison, decisionPending, completed, archived }

DateTime? _date(Object? v) => v == null ? null : DateTime.parse(v as String);

/// Raporlarda kullanılan şirket bilgileri (tek şirket; hesap yok).
class CompanyProfile {
  const CompanyProfile({
    this.name = '',
    this.address = '',
    this.phone = '',
    this.email = '',
    this.website = '',
    this.description = '',
    this.logoPath,
  });

  final String name;
  final String address;
  final String phone;
  final String email;
  final String website;
  final String description;

  /// Uygulama klasöründeki logo dosyası.
  final String? logoPath;

  bool get isEmpty => name.isEmpty && address.isEmpty && phone.isEmpty && email.isEmpty && website.isEmpty;

  CompanyProfile copyWith({
    String? name,
    String? address,
    String? phone,
    String? email,
    String? website,
    String? description,
    String? Function()? logoPath,
  }) =>
      CompanyProfile(
        name: name ?? this.name,
        address: address ?? this.address,
        phone: phone ?? this.phone,
        email: email ?? this.email,
        website: website ?? this.website,
        description: description ?? this.description,
        logoPath: logoPath == null ? this.logoPath : logoPath(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'address': address,
        'phone': phone,
        'email': email,
        'website': website,
        'description': description,
        'logoPath': logoPath,
      };

  factory CompanyProfile.fromJson(Map<String, dynamic> j) => CompanyProfile(
        name: j['name'] as String? ?? '',
        address: j['address'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        email: j['email'] as String? ?? '',
        website: j['website'] as String? ?? '',
        description: j['description'] as String? ?? '',
        logoPath: j['logoPath'] as String?,
      );
}

class ProcurementProject {
  const ProcurementProject({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.refNo = '',
    this.deadline,
    this.status = ProjectStatus.draft,
    this.statusBeforeArchive,
    this.compareCurrency = '',
    this.rates = const {},
  });

  final String id;
  final String name;
  final String description;
  final String refNo;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deadline;
  final ProjectStatus status;

  /// Arşivden açılınca dönülecek durum.
  final ProjectStatus? statusBeforeArchive;

  /// Teklifleri karşılaştırma para birimi; boşsa yalnız aynı para birimindeki teklifler karşılaştırılır.
  final String compareCurrency;

  /// Elle kurlar: 1 [key] = değer × [compareCurrency].
  final Map<String, double> rates;

  bool get archived => status == ProjectStatus.archived;

  ProcurementProject copyWith({
    String? name,
    String? description,
    String? refNo,
    DateTime? updatedAt,
    DateTime? Function()? deadline,
    ProjectStatus? status,
    ProjectStatus? Function()? statusBeforeArchive,
    String? compareCurrency,
    Map<String, double>? rates,
  }) =>
      ProcurementProject(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        refNo: refNo ?? this.refNo,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        deadline: deadline == null ? this.deadline : deadline(),
        status: status ?? this.status,
        statusBeforeArchive: statusBeforeArchive == null ? this.statusBeforeArchive : statusBeforeArchive(),
        compareCurrency: compareCurrency ?? this.compareCurrency,
        rates: rates ?? this.rates,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'refNo': refNo,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'deadline': deadline?.toIso8601String(),
        'status': status.name,
        'statusBeforeArchive': statusBeforeArchive?.name,
        'compareCurrency': compareCurrency,
        'rates': rates,
      };

  factory ProcurementProject.fromJson(Map<String, dynamic> j) => ProcurementProject(
        id: j['id'] as String,
        name: j['name'] as String,
        description: j['description'] as String? ?? '',
        refNo: j['refNo'] as String? ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
        deadline: _date(j['deadline']),
        status: ProjectStatus.values.asNameMap()[j['status']] ?? ProjectStatus.draft,
        statusBeforeArchive: ProjectStatus.values.asNameMap()[j['statusBeforeArchive']],
        compareCurrency: j['compareCurrency'] as String? ?? '',
        rates: {
          for (final e in (j['rates'] as Map? ?? const {}).entries) e.key as String: (e.value as num).toDouble(),
        },
      );
}

/// Projedeki üretim hattı; her hat kendi tedarikçi adaylarıyla ayrı değerlendirilir.
class ProductionLine {
  const ProductionLine({
    required this.id,
    required this.projectId,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.requirements = '',
    this.capacity = '',
    this.budget,
    this.currency = '',
    this.archived = false,
    this.supplierIds = const [],
  });

  final String id;
  final String projectId;
  final String name;
  final String description;

  /// Teknik gereksinimler (serbest metin).
  final String requirements;

  /// Hedef üretim kapasitesi (serbest metin, ör. «500 t/aý»).
  final String capacity;
  final double? budget;

  /// ISO kodu (USD, CNY…), büyük harf; boş olabilir.
  final String currency;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool archived;

  /// Aday firmalar, eklenme sırasıyla.
  final List<String> supplierIds;

  ProductionLine copyWith({
    String? name,
    String? description,
    String? requirements,
    String? capacity,
    double? Function()? budget,
    String? currency,
    DateTime? updatedAt,
    bool? archived,
    List<String>? supplierIds,
  }) =>
      ProductionLine(
        id: id,
        projectId: projectId,
        name: name ?? this.name,
        description: description ?? this.description,
        requirements: requirements ?? this.requirements,
        capacity: capacity ?? this.capacity,
        budget: budget == null ? this.budget : budget(),
        currency: currency ?? this.currency,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        archived: archived ?? this.archived,
        supplierIds: supplierIds ?? this.supplierIds,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'name': name,
        'description': description,
        'requirements': requirements,
        'capacity': capacity,
        'budget': budget,
        'currency': currency,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'archived': archived,
        'supplierIds': supplierIds,
      };

  factory ProductionLine.fromJson(Map<String, dynamic> j) => ProductionLine(
        id: j['id'] as String,
        projectId: j['projectId'] as String,
        name: j['name'] as String,
        description: j['description'] as String? ?? '',
        requirements: j['requirements'] as String? ?? '',
        capacity: j['capacity'] as String? ?? '',
        budget: (j['budget'] as num?)?.toDouble(),
        currency: j['currency'] as String? ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
        archived: j['archived'] as bool? ?? false,
        supplierIds: [for (final e in j['supplierIds'] as List? ?? const []) e as String],
      );
}

/// Tedarikçinin düzenlenebilir bilgileri.
class SupplierDetails {
  const SupplierDetails({
    this.name = '',
    this.nameZh = '',
    this.nameEn = '',
    this.address = '',
    this.addressZh = '',
    this.addressEn = '',
    this.country = '',
    this.city = '',
    this.website = '',
    this.email = '',
    this.phone = '',
    this.contactPerson = '',
    this.contactPosition = '',
    this.notes = '',
    this.placeId,
  });

  final String name;
  final String nameZh;
  final String nameEn;
  final String address;
  final String addressZh;
  final String addressEn;
  final String country;
  final String city;
  final String website;
  final String email;
  final String phone;
  final String contactPerson;
  final String contactPosition;
  final String notes;

  /// Haritadaki yer (isteğe bağlı); denetleyici yalnız kimliği bilir.
  final String? placeId;

  SupplierDetails copyWith({
    String? name,
    String? nameZh,
    String? nameEn,
    String? address,
    String? addressZh,
    String? addressEn,
    String? country,
    String? city,
    String? website,
    String? email,
    String? phone,
    String? contactPerson,
    String? contactPosition,
    String? notes,
    String? Function()? placeId,
  }) =>
      SupplierDetails(
        name: name ?? this.name,
        nameZh: nameZh ?? this.nameZh,
        nameEn: nameEn ?? this.nameEn,
        address: address ?? this.address,
        addressZh: addressZh ?? this.addressZh,
        addressEn: addressEn ?? this.addressEn,
        country: country ?? this.country,
        city: city ?? this.city,
        website: website ?? this.website,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        contactPerson: contactPerson ?? this.contactPerson,
        contactPosition: contactPosition ?? this.contactPosition,
        notes: notes ?? this.notes,
        placeId: placeId == null ? this.placeId : placeId(),
      );

  /// Metin alanları kırpılmış kopya.
  SupplierDetails trimmed() => SupplierDetails(
        name: name.trim(),
        nameZh: nameZh.trim(),
        nameEn: nameEn.trim(),
        address: address.trim(),
        addressZh: addressZh.trim(),
        addressEn: addressEn.trim(),
        country: country.trim(),
        city: city.trim(),
        website: website.trim(),
        email: email.trim(),
        phone: phone.trim(),
        contactPerson: contactPerson.trim(),
        contactPosition: contactPosition.trim(),
        notes: notes.trim(),
        placeId: placeId,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'nameZh': nameZh,
        'nameEn': nameEn,
        'address': address,
        'addressZh': addressZh,
        'addressEn': addressEn,
        'country': country,
        'city': city,
        'website': website,
        'email': email,
        'phone': phone,
        'contactPerson': contactPerson,
        'contactPosition': contactPosition,
        'notes': notes,
        'placeId': placeId,
      };

  factory SupplierDetails.fromJson(Map<String, dynamic> j) {
    String t(String k) => j[k] as String? ?? '';
    return SupplierDetails(
      name: t('name'),
      nameZh: t('nameZh'),
      nameEn: t('nameEn'),
      address: t('address'),
      addressZh: t('addressZh'),
      addressEn: t('addressEn'),
      country: t('country'),
      city: t('city'),
      website: t('website'),
      email: t('email'),
      phone: t('phone'),
      contactPerson: t('contactPerson'),
      contactPosition: t('contactPosition'),
      notes: t('notes'),
      placeId: j['placeId'] as String?,
    );
  }
}

/// Merkezi tedarikçi kaydı: aynı firma projeler arasında yeniden kullanılır, kopyalanmaz.
class Supplier {
  const Supplier({
    required this.id,
    required this.details,
    required this.createdAt,
    required this.updatedAt,
    this.archived = false,
  });

  final String id;
  final SupplierDetails details;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool archived;

  Supplier copyWith({SupplierDetails? details, DateTime? updatedAt, bool? archived}) => Supplier(
        id: id,
        details: details ?? this.details,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        archived: archived ?? this.archived,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        ...details.toJson(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'archived': archived,
      };

  factory Supplier.fromJson(Map<String, dynamic> j) => Supplier(
        id: j['id'] as String,
        details: SupplierDetails.fromJson(j),
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
        archived: j['archived'] as bool? ?? false,
      );
}

/// Hat soru formundaki soru: Soraglar kütüphanesindeki sorunun kopyası.
/// [id] hat içinde kalıcıdır: aynı kaynak soru sonraki sürümlerde aynı id'yi taşır.
class FormQuestion {
  const FormQuestion({
    required this.id,
    required this.sourceId,
    required this.title,
    required this.type,
    this.description = '',
    this.options = const [],
    this.required = false,
    this.unit = '',
    this.groupId,
    this.groupName = '',
  });

  factory FormQuestion.snapshot(QuestionTemplate t, {required String id, String groupName = ''}) => FormQuestion(
        id: id,
        sourceId: t.id,
        title: t.title,
        description: t.description,
        type: t.type,
        options: t.options,
        required: t.required,
        unit: t.unit,
        groupId: t.groupId,
        groupName: groupName,
      );

  final String id;
  final String sourceId;
  final String title;
  final String description;
  final AnswerType type;
  final List<ChoiceOption> options;
  final bool required;
  final String unit;
  final String? groupId;

  /// Kategori adı, kopyalandığı andaki hâliyle.
  final String groupName;

  /// Kütüphanedeki güncel metinle yenilenmiş kopya; id ve zorunluluk korunur.
  FormQuestion refreshedFrom(QuestionTemplate t, String groupName) =>
      FormQuestion.snapshot(t, id: id, groupName: groupName).copyWith(required: required);

  FormQuestion copyWith({bool? required}) => FormQuestion(
        id: id,
        sourceId: sourceId,
        title: title,
        description: description,
        type: type,
        options: options,
        required: required ?? this.required,
        unit: unit,
        groupId: groupId,
        groupName: groupName,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sourceId': sourceId,
        'title': title,
        'description': description,
        'type': type.name,
        'options': [for (final o in options) o.toJson()],
        'required': required,
        'unit': unit,
        'groupId': groupId,
        'groupName': groupName,
      };

  factory FormQuestion.fromJson(Map<String, dynamic> j) => FormQuestion(
        id: j['id'] as String,
        sourceId: j['sourceId'] as String? ?? '',
        title: j['title'] as String? ?? '',
        description: j['description'] as String? ?? '',
        type: AnswerType.values.asNameMap()[j['type']] ?? AnswerType.shortText,
        options: [for (final o in j['options'] as List? ?? const []) ChoiceOption.fromJson(o as Map<String, dynamic>)],
        required: j['required'] == true,
        unit: j['unit'] as String? ?? '',
        groupId: j['groupId'] as String?,
        groupName: j['groupName'] as String? ?? '',
      );
}

/// Yayımlanmış (donmuş) soru formu sürümü. Hattın bütün firmaları aynı sürümü alır.
class QuestionnaireVersion {
  const QuestionnaireVersion({required this.no, required this.publishedAt, required this.questions});
  final int no;
  final DateTime publishedAt;
  final List<FormQuestion> questions;

  Map<String, dynamic> toJson() => {
        'no': no,
        'publishedAt': publishedAt.toIso8601String(),
        'questions': [for (final q in questions) q.toJson()],
      };

  factory QuestionnaireVersion.fromJson(Map<String, dynamic> j) => QuestionnaireVersion(
        no: (j['no'] as num).toInt(),
        publishedAt: DateTime.parse(j['publishedAt'] as String),
        questions: [
          for (final q in j['questions'] as List? ?? const []) FormQuestion.fromJson(q as Map<String, dynamic>)
        ],
      );
}

/// Yalnız bir firmaya sorulan ek soru («goşmaça»); ortak karşılaştırmaya girmez.
class ExtraQuestion {
  const ExtraQuestion({required this.supplierId, required this.question});
  final String supplierId;
  final FormQuestion question;

  Map<String, dynamic> toJson() => {'supplierId': supplierId, 'question': question.toJson()};
  factory ExtraQuestion.fromJson(Map<String, dynamic> j) => ExtraQuestion(
      supplierId: j['supplierId'] as String, question: FormQuestion.fromJson(j['question'] as Map<String, dynamic>));
}

/// Bir firmaya hazırlanan Word soru formu: hangi sürümle, ne zaman, Kitaphana'daki hangi dosya.
class FormIssue {
  const FormIssue({
    required this.id,
    required this.supplierId,
    required this.versionNo,
    required this.createdAt,
    this.documentId,
  });
  final String id;
  final String supplierId;
  final int versionNo;
  final DateTime createdAt;
  final String? documentId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'supplierId': supplierId,
        'versionNo': versionNo,
        'createdAt': createdAt.toIso8601String(),
        'documentId': documentId,
      };

  factory FormIssue.fromJson(Map<String, dynamic> j) => FormIssue(
        id: j['id'] as String,
        supplierId: j['supplierId'] as String,
        versionNo: (j['versionNo'] as num).toInt(),
        createdAt: DateTime.parse(j['createdAt'] as String),
        documentId: j['documentId'] as String?,
      );
}

/// Hattın soru formu: yayımlanmış sürümler, düzenlenen taslak (yoksa null) ve firmaya özel ek sorular.
class LineForm {
  const LineForm(
      {required this.lineId, this.versions = const [], this.draft, this.extras = const [], this.issues = const []});
  final String lineId;
  final List<QuestionnaireVersion> versions;
  final List<FormQuestion>? draft;
  final List<ExtraQuestion> extras;

  /// Firmalara hazırlanan Word formları, eskiden yeniye.
  final List<FormIssue> issues;

  LineForm copyWith({
    List<QuestionnaireVersion>? versions,
    List<FormQuestion>? Function()? draft,
    List<ExtraQuestion>? extras,
    List<FormIssue>? issues,
  }) =>
      LineForm(
        lineId: lineId,
        versions: versions ?? this.versions,
        draft: draft == null ? this.draft : draft(),
        extras: extras ?? this.extras,
        issues: issues ?? this.issues,
      );

  Map<String, dynamic> toJson() => {
        'lineId': lineId,
        'versions': [for (final v in versions) v.toJson()],
        'draft': draft == null ? null : [for (final q in draft!) q.toJson()],
        'extras': [for (final e in extras) e.toJson()],
        'issues': [for (final i in issues) i.toJson()],
      };

  factory LineForm.fromJson(Map<String, dynamic> j) => LineForm(
        lineId: j['lineId'] as String,
        versions: [
          for (final v in j['versions'] as List? ?? const []) QuestionnaireVersion.fromJson(v as Map<String, dynamic>)
        ],
        draft: j['draft'] == null
            ? null
            : [for (final q in j['draft'] as List) FormQuestion.fromJson(q as Map<String, dynamic>)],
        extras: [for (final e in j['extras'] as List? ?? const []) ExtraQuestion.fromJson(e as Map<String, dynamic>)],
        issues: [for (final i in j['issues'] as List? ?? const []) FormIssue.fromJson(i as Map<String, dynamic>)],
      );
}

/// Bir firmanın bir hattaki bir form sürümüne verdiği cevaplar (soru id → cevap).
/// Firma A'nın cevabı yapısal olarak B'ye karışamaz: her kayıt tek firmadır.
class SupplierSubmission {
  const SupplierSubmission({
    required this.id,
    required this.lineId,
    required this.supplierId,
    required this.versionNo,
    required this.createdAt,
    required this.updatedAt,
    this.answers = const {},
    this.documentIds = const [],
  });
  final String id;
  final String lineId;
  final String supplierId;
  final int versionNo;
  final Map<String, QuestionAnswer> answers;

  /// Cevapların geldiği Kitaphana belgeleri (Word).
  final List<String> documentIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  SupplierSubmission copyWith({Map<String, QuestionAnswer>? answers, List<String>? documentIds, DateTime? updatedAt}) =>
      SupplierSubmission(
        id: id,
        lineId: lineId,
        supplierId: supplierId,
        versionNo: versionNo,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        answers: answers ?? this.answers,
        documentIds: documentIds ?? this.documentIds,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'lineId': lineId,
        'supplierId': supplierId,
        'versionNo': versionNo,
        'answers': {for (final e in answers.entries) e.key: e.value.toJson()},
        'documentIds': documentIds,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory SupplierSubmission.fromJson(Map<String, dynamic> j) => SupplierSubmission(
        id: j['id'] as String,
        lineId: j['lineId'] as String,
        supplierId: j['supplierId'] as String,
        versionNo: (j['versionNo'] as num).toInt(),
        answers: {
          for (final e in (j['answers'] as Map? ?? const {}).entries)
            e.key as String: QuestionAnswer.fromJson(e.value as Map<String, dynamic>),
        },
        documentIds: [for (final d in j['documentIds'] as List? ?? const []) d as String],
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}

/// Tutar ve kendi para birimi (ISO kodu, büyük harf). Farklı para birimleri kur olmadan toplanmaz.
class Money {
  const Money(this.amount, this.currency);
  final double amount;
  final String currency;

  Money normalized() => Money(amount, currency.trim().toUpperCase());

  Map<String, dynamic> toJson() => {'amount': amount, 'currency': currency};
  static Money? fromJson(Object? j) =>
      j is Map ? Money((j['amount'] as num).toDouble(), j['currency'] as String? ?? '') : null;

  @override
  bool operator ==(Object other) => other is Money && other.amount == amount && other.currency == currency;
  @override
  int get hashCode => Object.hash(amount, currency);
  @override
  String toString() => '$amount $currency';
}

/// Teklif kalemleri (isteğe bağlı).
enum QuoteItemKind { equipment, transport, installation, commissioning, training, tax, other }

/// Firmanın ticari teklifi (bir hat için; bir firmanın birden çok teklifi olabilir).
class Quotation {
  const Quotation({
    required this.id,
    required this.lineId,
    required this.supplierId,
    required this.createdAt,
    required this.updatedAt,
    this.number = '',
    this.date,
    this.validUntil,
    this.total,
    this.items = const {},
    this.payment = '',
    this.delivery = '',
    this.warranty = '',
    this.notes = '',
    this.documentIds = const [],
  });
  final String id;
  final String lineId;
  final String supplierId;
  final String number;
  final DateTime? date;
  final DateTime? validUntil;

  /// Teklifteki toplam (elle).
  final Money? total;
  final Map<QuoteItemKind, Money> items;
  final String payment;
  final String delivery;
  final String warranty;
  final String notes;

  /// Asıl teklif belgeleri (Kitaphana).
  final List<String> documentIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Toplam fiyat: elle girilen; yoksa kalemler aynı para birimindeyse toplamları; yoksa null.
  Money? get totalPrice {
    if (total != null) return total;
    if (items.isEmpty) return null;
    final cur = items.values.first.currency;
    if (items.values.any((m) => m.currency != cur)) return null;
    return Money(items.values.fold<double>(0, (s, m) => s + m.amount), cur);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'lineId': lineId,
        'supplierId': supplierId,
        'number': number,
        'date': date?.toIso8601String(),
        'validUntil': validUntil?.toIso8601String(),
        'total': total?.toJson(),
        'items': {for (final e in items.entries) e.key.name: e.value.toJson()},
        'payment': payment,
        'delivery': delivery,
        'warranty': warranty,
        'notes': notes,
        'documentIds': documentIds,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Quotation.fromJson(Map<String, dynamic> j) => Quotation(
        id: j['id'] as String,
        lineId: j['lineId'] as String,
        supplierId: j['supplierId'] as String,
        number: j['number'] as String? ?? '',
        date: _date(j['date']),
        validUntil: _date(j['validUntil']),
        total: Money.fromJson(j['total']),
        items: {
          for (final e in (j['items'] as Map? ?? const {}).entries)
            if (QuoteItemKind.values.asNameMap()[e.key] case final k?)
              if (Money.fromJson(e.value) case final m?) k: m,
        },
        payment: j['payment'] as String? ?? '',
        delivery: j['delivery'] as String? ?? '',
        warranty: j['warranty'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        documentIds: [for (final d in j['documentIds'] as List? ?? const []) d as String],
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}

/// Teklif düzenleyicinin verisi; [id] null ise yeni teklif.
class QuoteDraft {
  const QuoteDraft({
    required this.lineId,
    required this.supplierId,
    this.id,
    this.number = '',
    this.date,
    this.validUntil,
    this.total,
    this.items = const {},
    this.payment = '',
    this.delivery = '',
    this.warranty = '',
    this.notes = '',
    this.documentIds = const [],
  });

  factory QuoteDraft.from(Quotation q) => QuoteDraft(
        id: q.id,
        lineId: q.lineId,
        supplierId: q.supplierId,
        number: q.number,
        date: q.date,
        validUntil: q.validUntil,
        total: q.total,
        items: q.items,
        payment: q.payment,
        delivery: q.delivery,
        warranty: q.warranty,
        notes: q.notes,
        documentIds: q.documentIds,
      );

  final String? id;
  final String lineId;
  final String supplierId;
  final String number;
  final DateTime? date;
  final DateTime? validUntil;
  final Money? total;
  final Map<QuoteItemKind, Money> items;
  final String payment;
  final String delivery;
  final String warranty;
  final String notes;
  final List<String> documentIds;

  QuoteDraft copyWith({String? number, Money? Function()? total, List<String>? documentIds}) => QuoteDraft(
        id: id,
        lineId: lineId,
        supplierId: supplierId,
        number: number ?? this.number,
        date: date,
        validUntil: validUntil,
        total: total == null ? this.total : total(),
        items: items,
        payment: payment,
        delivery: delivery,
        warranty: warranty,
        notes: notes,
        documentIds: documentIds ?? this.documentIds,
      );
}

/// `proc_v1` kaydının tamamı.
/// Ölçütün yönü: yüksek değer mi iyi, düşük mü (fiyat, teslim süresi).
enum ScoreDirection { higher, lower }

/// Hattın değerlendirme ölçütü. Fiyata ya da sayı sorusuna bağlıysa puan önerilebilir; puanı yine kullanıcı verir.
class Criterion {
  const Criterion({
    required this.id,
    required this.name,
    this.weight = 0,
    this.direction = ScoreDirection.higher,
    this.linkPrice = false,
    this.questionId,
  });
  final String id;
  final String name;

  /// Yüzde (0–100); toplam 100 olmalı.
  final double weight;
  final ScoreDirection direction;
  final bool linkPrice;

  /// Bağlı sayı sorusu (FormQuestion.id; sürümler arasında aynı).
  final String? questionId;

  Criterion copyWith({
    String? name,
    double? weight,
    ScoreDirection? direction,
    bool? linkPrice,
    String? Function()? questionId,
  }) =>
      Criterion(
        id: id,
        name: name ?? this.name,
        weight: weight ?? this.weight,
        direction: direction ?? this.direction,
        linkPrice: linkPrice ?? this.linkPrice,
        questionId: questionId == null ? this.questionId : questionId(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'weight': weight,
        'direction': direction.name,
        'linkPrice': linkPrice,
        'questionId': questionId,
      };

  factory Criterion.fromJson(Map<String, dynamic> j) => Criterion(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        weight: (j['weight'] as num? ?? 0).toDouble(),
        direction: ScoreDirection.values.asNameMap()[j['direction']] ?? ScoreDirection.higher,
        linkPrice: j['linkPrice'] as bool? ?? false,
        questionId: j['questionId'] as String?,
      );

  @override
  bool operator ==(Object other) =>
      other is Criterion &&
      other.id == id &&
      other.name == name &&
      other.weight == weight &&
      other.direction == direction &&
      other.linkPrice == linkPrice &&
      other.questionId == questionId;

  @override
  int get hashCode => Object.hash(id, name, weight, direction, linkPrice, questionId);
}

/// Elle verilen puan (1..ölçek) ve açıklaması.
class Score {
  const Score(this.value, [this.note = '']);
  final int value;
  final String note;

  Map<String, dynamic> toJson() => {'value': value, 'note': note};
  factory Score.fromJson(Map<String, dynamic> j) => Score((j['value'] as num).toInt(), j['note'] as String? ?? '');

  @override
  bool operator ==(Object other) => other is Score && other.value == value && other.note == note;

  @override
  int get hashCode => Object.hash(value, note);
}

/// Hattın ağırlıklı değerlendirmesi: ölçek (5 ya da 10), ölçütler, puanlar (ölçüt → firma → puan).
class LineEvaluation {
  const LineEvaluation({required this.lineId, this.scale = 5, this.criteria = const [], this.scores = const {}});
  final String lineId;
  final int scale;
  final List<Criterion> criteria;
  final Map<String, Map<String, Score>> scores;

  bool get hasScores => scores.values.any((m) => m.isNotEmpty);

  LineEvaluation copyWith({int? scale, List<Criterion>? criteria, Map<String, Map<String, Score>>? scores}) =>
      LineEvaluation(
        lineId: lineId,
        scale: scale ?? this.scale,
        criteria: criteria ?? this.criteria,
        scores: scores ?? this.scores,
      );

  Map<String, dynamic> toJson() => {
        'lineId': lineId,
        'scale': scale,
        'criteria': [for (final c in criteria) c.toJson()],
        'scores': {
          for (final e in scores.entries) e.key: {for (final s in e.value.entries) s.key: s.value.toJson()},
        },
      };

  factory LineEvaluation.fromJson(Map<String, dynamic> j) => LineEvaluation(
        lineId: j['lineId'] as String,
        scale: (j['scale'] as num? ?? 5).toInt(),
        criteria: [for (final c in j['criteria'] as List? ?? const []) Criterion.fromJson(c as Map<String, dynamic>)],
        scores: {
          for (final e in (j['scores'] as Map? ?? const {}).entries)
            e.key as String: {
              for (final s in (e.value as Map).entries)
                s.key as String: Score.fromJson(s.value as Map<String, dynamic>),
            },
        },
      );
}

/// Hattın kazanan kararı ve o anki görüntüsü (sürüm, puan, fiyat, bütün firmaların sonucu).
/// Yeniden açılan karar silinmez: [reopenedAt] ve gerekçesiyle geçmişte kalır.
class LineDecision {
  const LineDecision({
    required this.id,
    required this.lineId,
    required this.supplierId,
    required this.decidedAt,
    this.versionNo,
    this.score,
    this.scoreComplete = false,
    this.totals = const {},
    this.price,
    this.strengths = '',
    this.weaknesses = '',
    this.notes = '',
    this.reopenedAt,
    this.reopenNote = '',
  });
  final String id;
  final String lineId;
  final String supplierId;
  final DateTime decidedAt;
  final int? versionNo;

  /// Kazananın ağırlıklı sonucu (0–100); değerlendirme eksikse null.
  final double? score;
  final bool scoreComplete;

  /// Karar anında bütün adayların sonucu.
  final Map<String, double?> totals;
  final Money? price;
  final String strengths;
  final String weaknesses;
  final String notes;
  final DateTime? reopenedAt;
  final String reopenNote;

  bool get active => reopenedAt == null;

  LineDecision reopened(DateTime at, String note) => LineDecision(
        id: id,
        lineId: lineId,
        supplierId: supplierId,
        decidedAt: decidedAt,
        versionNo: versionNo,
        score: score,
        scoreComplete: scoreComplete,
        totals: totals,
        price: price,
        strengths: strengths,
        weaknesses: weaknesses,
        notes: notes,
        reopenedAt: at,
        reopenNote: note,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'lineId': lineId,
        'supplierId': supplierId,
        'decidedAt': decidedAt.toIso8601String(),
        'versionNo': versionNo,
        'score': score,
        'scoreComplete': scoreComplete,
        'totals': totals,
        'price': price?.toJson(),
        'strengths': strengths,
        'weaknesses': weaknesses,
        'notes': notes,
        'reopenedAt': reopenedAt?.toIso8601String(),
        'reopenNote': reopenNote,
      };

  factory LineDecision.fromJson(Map<String, dynamic> j) => LineDecision(
        id: j['id'] as String,
        lineId: j['lineId'] as String,
        supplierId: j['supplierId'] as String,
        decidedAt: DateTime.parse(j['decidedAt'] as String),
        versionNo: (j['versionNo'] as num?)?.toInt(),
        score: (j['score'] as num?)?.toDouble(),
        scoreComplete: j['scoreComplete'] as bool? ?? false,
        totals: {
          for (final e in (j['totals'] as Map? ?? const {}).entries) e.key as String: (e.value as num?)?.toDouble(),
        },
        price: Money.fromJson(j['price']),
        strengths: j['strengths'] as String? ?? '',
        weaknesses: j['weaknesses'] as String? ?? '',
        notes: j['notes'] as String? ?? '',
        reopenedAt: _date(j['reopenedAt']),
        reopenNote: j['reopenNote'] as String? ?? '',
      );
}

/// Projeye, hatta, firmaya ya da teklife eklenen foto/wideo/belge ([ownerId] o kaydın kimliği).
class ProcMedia {
  const ProcMedia({required this.ownerId, required this.attachment});
  final String ownerId;
  final AnswerAttachment attachment;

  Map<String, dynamic> toJson() => {'ownerId': ownerId, 'attachment': attachment.toJson()};
  factory ProcMedia.fromJson(Map<String, dynamic> j) => ProcMedia(
      ownerId: j['ownerId'] as String, attachment: AnswerAttachment.fromJson(j['attachment'] as Map<String, dynamic>));
}

class ProcData {
  const ProcData({
    this.company = const CompanyProfile(),
    this.projects = const [],
    this.lines = const [],
    this.suppliers = const [],
    this.forms = const [],
    this.submissions = const [],
    this.quotes = const [],
    this.evaluations = const [],
    this.decisions = const [],
    this.media = const [],
  });
  final CompanyProfile company;
  final List<ProcurementProject> projects;
  final List<ProductionLine> lines;
  final List<Supplier> suppliers;
  final List<LineForm> forms;
  final List<SupplierSubmission> submissions;
  final List<Quotation> quotes;
  final List<LineEvaluation> evaluations;
  final List<LineDecision> decisions;
  final List<ProcMedia> media;

  Map<String, dynamic> toJson() => {
        'schema': 1,
        'company': company.toJson(),
        'projects': [for (final p in projects) p.toJson()],
        'lines': [for (final l in lines) l.toJson()],
        'suppliers': [for (final s in suppliers) s.toJson()],
        'forms': [for (final f in forms) f.toJson()],
        'submissions': [for (final s in submissions) s.toJson()],
        'quotes': [for (final q in quotes) q.toJson()],
        'evaluations': [for (final e in evaluations) e.toJson()],
        'decisions': [for (final d in decisions) d.toJson()],
        'media': [for (final m in media) m.toJson()],
      };

  factory ProcData.fromJson(Map<String, dynamic> j) => ProcData(
        company: CompanyProfile.fromJson(j['company'] as Map<String, dynamic>? ?? const {}),
        projects: [
          for (final e in j['projects'] as List? ?? const []) ProcurementProject.fromJson(e as Map<String, dynamic>)
        ],
        lines: [for (final e in j['lines'] as List? ?? const []) ProductionLine.fromJson(e as Map<String, dynamic>)],
        suppliers: [for (final e in j['suppliers'] as List? ?? const []) Supplier.fromJson(e as Map<String, dynamic>)],
        forms: [for (final e in j['forms'] as List? ?? const []) LineForm.fromJson(e as Map<String, dynamic>)],
        submissions: [
          for (final e in j['submissions'] as List? ?? const []) SupplierSubmission.fromJson(e as Map<String, dynamic>)
        ],
        quotes: [for (final e in j['quotes'] as List? ?? const []) Quotation.fromJson(e as Map<String, dynamic>)],
        evaluations: [
          for (final e in j['evaluations'] as List? ?? const []) LineEvaluation.fromJson(e as Map<String, dynamic>)
        ],
        decisions: [
          for (final e in j['decisions'] as List? ?? const []) LineDecision.fromJson(e as Map<String, dynamic>)
        ],
        media: [for (final e in j['media'] as List? ?? const []) ProcMedia.fromJson(e as Map<String, dynamic>)],
      );
}
