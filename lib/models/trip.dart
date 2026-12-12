import 'leg.dart';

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
  }) =>
      TripSettings(
        arrivalName: arrivalName ?? this.arrivalName,
        arrivalCode: arrivalCode ?? this.arrivalCode,
        arrival: arrival ?? this.arrival,
        firstDestinationId: clearFirstDestination ? null : (firstDestinationId ?? this.firstDestinationId),
        setupCompleted: setupCompleted ?? this.setupCompleted,
        manualStart: clearManualStart ? null : (manualStart ?? this.manualStart),
        manualStartName: clearManualStart ? '' : (manualStartName ?? this.manualStartName),
      );

  Map<String, dynamic> toJson() => {
        'arrivalName': arrivalName,
        'arrivalCode': arrivalCode,
        'arrival': arrival == null ? null : [arrival!.$1, arrival!.$2],
        'firstDestinationId': firstDestinationId,
        'setupCompleted': setupCompleted,
        'manualStart': manualStart == null ? null : [manualStart!.$1, manualStart!.$2],
        'manualStartName': manualStartName,
      };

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
    );
  }
}
