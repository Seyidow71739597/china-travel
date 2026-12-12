import 'leg.dart';

/// Gezinin sıralı şehirlerinden biri. Yerler en yakın şehre düşer; [point] GCJ-02.
class TripStage {
  const TripStage({required this.name, required this.point});
  final String name;
  final LatLng point;

  Map<String, dynamic> toJson() => {'name': name, 'point': [point.$1, point.$2]};

  factory TripStage.fromJson(Map<String, dynamic> j) {
    final p = j['point'] as List;
    return TripStage(name: (j['name'] as String?) ?? '', point: ((p[0] as num).toDouble(), (p[1] as num).toDouble()));
  }
}

/// Tek gezinin başlangıç ayarı (yeni gezi listesi değildir).
/// Kalkış her zaman Aşgabat halkara howa menzili; burada saklanmaz.
class TripSettings {
  const TripSettings({
    this.arrivalName = '',
    this.arrivalCode = '',
    this.arrival,
    this.firstDestinationId,
    this.setupCompleted = false,
    this.manualStart,
    this.manualStartName = '',
    this.stages = const [],
    this.startDate,
    this.endDate,
  });

  final String arrivalName;

  /// IATA kodu; koordinatla eklenen havalimanında boş.
  final String arrivalCode;

  /// Varış havalimanı, GCJ-02; seçilmediyse null.
  final LatLng? arrival;

  /// İlk gidilecek yer (myhmanhana vb.).
  final String? firstDestinationId;

  /// İlk açılış ekranı bir daha gösterilmesin (kaydedildi ya da «Soňrak»).
  final bool setupCompleted;

  /// Elle seçilen rota başlangıcı (GCJ-02); varsa telefonun konumu istenmez.
  final LatLng? manualStart;
  final String manualStartName;

  /// Şehir sırası; boşsa bütün yerler tek tur gibi sıralanır.
  final List<TripStage> stages;

  /// Gezinin ilk ve son günü (yalnız tarih).
  final DateTime? startDate;
  final DateTime? endDate;

  TripSettings copyWith({
    String? arrivalName,
    String? arrivalCode,
    LatLng? arrival,
    String? firstDestinationId,
    bool clearFirstDestination = false,
    bool? setupCompleted,
    LatLng? manualStart,
    String? manualStartName,
    bool clearManualStart = false,
    List<TripStage>? stages,
    DateTime? startDate,
    DateTime? endDate,
    bool clearDates = false,
  }) =>
      TripSettings(
        arrivalName: arrivalName ?? this.arrivalName,
        arrivalCode: arrivalCode ?? this.arrivalCode,
        arrival: arrival ?? this.arrival,
        firstDestinationId: clearFirstDestination ? null : (firstDestinationId ?? this.firstDestinationId),
        setupCompleted: setupCompleted ?? this.setupCompleted,
        manualStart: clearManualStart ? null : (manualStart ?? this.manualStart),
        manualStartName: clearManualStart ? '' : (manualStartName ?? this.manualStartName),
        stages: stages ?? this.stages,
        startDate: clearDates ? null : (startDate ?? this.startDate),
        endDate: clearDates ? null : (endDate ?? this.endDate),
      );

  Map<String, dynamic> toJson() => {
        'arrivalName': arrivalName,
        'arrivalCode': arrivalCode,
        'arrival': arrival == null ? null : [arrival!.$1, arrival!.$2],
        'firstDestinationId': firstDestinationId,
        'setupCompleted': setupCompleted,
        'manualStart': manualStart == null ? null : [manualStart!.$1, manualStart!.$2],
        'manualStartName': manualStartName,
        'stages': [for (final st in stages) st.toJson()],
        'startDate': startDate == null ? null : _day(startDate!),
        'endDate': endDate == null ? null : _day(endDate!),
      };

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  static DateTime? _parseDay(Object? v) {
    final d = v is String ? DateTime.tryParse(v) : null;
    return d == null ? null : DateTime(d.year, d.month, d.day);
  }

  factory TripSettings.fromJson(Map<String, dynamic> j) {
    final a = j['arrival'] as List?;
    final m = j['manualStart'] as List?;
    return TripSettings(
      arrivalName: (j['arrivalName'] as String?) ?? '',
      arrivalCode: (j['arrivalCode'] as String?) ?? '',
      arrival: a == null ? null : ((a[0] as num).toDouble(), (a[1] as num).toDouble()),
      firstDestinationId: j['firstDestinationId'] as String?,
      setupCompleted: (j['setupCompleted'] as bool?) ?? false,
      manualStart: m == null ? null : ((m[0] as num).toDouble(), (m[1] as num).toDouble()),
      manualStartName: (j['manualStartName'] as String?) ?? '',
      stages: [
        for (final e in ((j['stages'] as List?) ?? const []).whereType<Map<String, dynamic>>()) TripStage.fromJson(e),
      ],
      startDate: _parseDay(j['startDate']),
      endDate: _parseDay(j['endDate']),
    );
  }
}
