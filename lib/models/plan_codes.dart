/// Servislerin ürettiği kodlar. Metne çeviri arayüzde (ARB) yapılır.
enum PlanWarning { noApiKey, quotaExceeded, connectionError, apiError, noLocation, farFromStart, startAirport, beyondEndDate }

enum AppError { invalidKey, quotaExceeded, network, noPlaces, allVisited, other }

/// Bilinmeyen adları atlayarak enum listesi okur.
List<T> enumListFromJson<T extends Enum>(List<T> values, Object? raw) {
  if (raw is! List) return [];
  final byName = {for (final v in values) v.name: v};
  return [
    for (final e in raw)
      if (byName[e] != null) byName[e]!,
  ];
}
