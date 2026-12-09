// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'China Travel';

  @override
  String get noConnection =>
      'Нет подключения. Для карты подключитесь через VPN';

  @override
  String get retry => 'Повторить';

  @override
  String get noConnectionNav =>
      'Нет доступа к Google. Для Google Maps подключитесь через VPN';

  @override
  String get openInGoogleMaps => 'Открыть в Google Maps';

  @override
  String openInGoogleMapsPart(int n) {
    return 'Google Maps, часть $n';
  }

  @override
  String get mapNormal => 'Обычная';

  @override
  String get mapSatellite => 'Спутник';

  @override
  String get addPlace => 'Добавить место';

  @override
  String get planRoute => 'Рассчитать маршрут';

  @override
  String get planning => 'Считаю маршрут…';

  @override
  String get go => 'Ехать';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get delete => 'Удалить';

  @override
  String get settings => 'Настройки';

  @override
  String get language => 'Язык';

  @override
  String hoursN(int n) {
    return '$n ч';
  }

  @override
  String get searchHint => 'Найти место';

  @override
  String get searchNeedsKey => 'Для поиска нужен ключ Google';

  @override
  String get notFound => 'Ничего не найдено';

  @override
  String get linkHint => 'Ссылка Google Maps или «широта, долгота»';

  @override
  String get invalidLink => 'Не удалось распознать ссылку';

  @override
  String get coordSystemQuestion => 'Откуда эти координаты?';

  @override
  String get coordGcj => 'Google Maps (Китай)';

  @override
  String get coordWgs => 'GPS / фото (WGS-84)';

  @override
  String get nameLabel => 'Название';

  @override
  String get newPlace => 'Новое место';

  @override
  String get category => 'Категория';

  @override
  String get catFactory => 'Фабрика';

  @override
  String get catBazaar => 'Рынок';

  @override
  String get catMarket => 'Магазин';

  @override
  String get catRestaurant => 'Ресторан';

  @override
  String get catOffice => 'Офис';

  @override
  String get catOther => 'Другое';

  @override
  String get visitDuration => 'Время на месте';

  @override
  String get note => 'Заметка';

  @override
  String get website => 'Сайт';

  @override
  String get websiteHint => 'Адрес сайта (необязательно)';

  @override
  String get openWebsite => 'Открыть сайт';

  @override
  String deleted(String name) {
    return 'Удалено: $name';
  }

  @override
  String get undo => 'Отменить';

  @override
  String get deleteAll => 'Удалить все места';

  @override
  String get deleteAllConfirm => 'Удалить все места? Это нельзя отменить.';

  @override
  String get address => 'Адрес';

  @override
  String get emptyList => 'Мест пока нет. Начните с «Добавить место».';

  @override
  String get yourLocation => 'Ваше местоположение';

  @override
  String get reasonNearestToYou => 'Ближе всего к вам';

  @override
  String get reasonFirstInList => 'Первое в списке';

  @override
  String reasonNearestNext(String prev) {
    return 'Ближе всего от «$prev»';
  }

  @override
  String reasonNext(String prev) {
    return 'Дальше от «$prev»';
  }

  @override
  String get warnNoApiKey => 'Нет ключа Google: время примерное';

  @override
  String get warnQuota => 'Лимит Google исчерпан: время примерное';

  @override
  String get warnConnection => 'Нет связи с Google: время примерное';

  @override
  String get warnApiError => 'Ошибка Google: часть времени примерная';

  @override
  String get warnNoLocation =>
      'Местоположение не найдено: начали с первого места';

  @override
  String get warnFarFromStart => 'Вы не в Китае: начали с первого места';

  @override
  String get addSamplePlaces => 'Добавить тестовые места';

  @override
  String get errInvalidKey => 'Ключ Google не подходит';

  @override
  String get errQuota => 'Лимит Google исчерпан';

  @override
  String get errNetwork => 'Нет связи';

  @override
  String get errNoPlaces => 'Сначала добавьте места';

  @override
  String get checkUpdate => 'Проверить обновление';

  @override
  String currentVersion(String v) {
    return 'Версия: $v';
  }

  @override
  String get upToDate => 'У вас последняя версия';

  @override
  String updateAvailable(String v) {
    return 'Новая версия: $v';
  }

  @override
  String get downloadUpdate => 'Скачать';

  @override
  String downloading(int p) {
    return 'Загрузка… $p%';
  }

  @override
  String get updateError => 'Не удалось проверить обновление';

  @override
  String get downloadError => 'Не удалось скачать';

  @override
  String get holdToDelete => 'Удерживайте, чтобы удалить';

  @override
  String get deletedDone => 'Удалено';

  @override
  String placesSummary(int n, int m) {
    return '$n мест · $m посещено';
  }

  @override
  String get welcome => 'Добро пожаловать';

  @override
  String get errAllVisited => 'Все места посещены';

  @override
  String get visited => 'Посещено';

  @override
  String get markVisited => 'Отметить посещённым';

  @override
  String get photos => 'Фото';

  @override
  String get takePhoto => 'Снять';

  @override
  String get fromGallery => 'Из галереи';

  @override
  String get deletePhoto => 'Удалить фото';

  @override
  String get errOther => 'Что-то пошло не так';

  @override
  String durMinutes(int m) {
    return '$m мин';
  }

  @override
  String durHoursMinutes(int h, int m) {
    return '$h ч $m мин';
  }

  @override
  String meters(int m) {
    return '$m м';
  }

  @override
  String kilometers(String km) {
    return '$km км';
  }
}
