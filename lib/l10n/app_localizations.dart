import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';
import 'app_localizations_tk.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ru'),
    Locale('tk')
  ];

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'China Travel'**
  String get appTitle;

  /// No description provided for @noConnection.
  ///
  /// In ru, this message translates to:
  /// **'Нет подключения. Для карты подключитесь через VPN'**
  String get noConnection;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @noConnectionNav.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к Google. Для Google Maps подключитесь через VPN'**
  String get noConnectionNav;

  /// No description provided for @openInGoogleMaps.
  ///
  /// In ru, this message translates to:
  /// **'Открыть в Google Maps'**
  String get openInGoogleMaps;

  /// No description provided for @openInGoogleMapsPart.
  ///
  /// In ru, this message translates to:
  /// **'Google Maps, часть {n}'**
  String openInGoogleMapsPart(int n);

  /// No description provided for @mapNormal.
  ///
  /// In ru, this message translates to:
  /// **'Обычная'**
  String get mapNormal;

  /// No description provided for @mapSatellite.
  ///
  /// In ru, this message translates to:
  /// **'Спутник'**
  String get mapSatellite;

  /// No description provided for @addPlace.
  ///
  /// In ru, this message translates to:
  /// **'Добавить место'**
  String get addPlace;

  /// No description provided for @planRoute.
  ///
  /// In ru, this message translates to:
  /// **'Рассчитать маршрут'**
  String get planRoute;

  /// No description provided for @planning.
  ///
  /// In ru, this message translates to:
  /// **'Считаю маршрут…'**
  String get planning;

  /// No description provided for @go.
  ///
  /// In ru, this message translates to:
  /// **'Ехать'**
  String get go;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get delete;

  /// No description provided for @settings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In ru, this message translates to:
  /// **'Язык'**
  String get language;

  /// No description provided for @hoursN.
  ///
  /// In ru, this message translates to:
  /// **'{n} ч'**
  String hoursN(int n);

  /// No description provided for @searchHint.
  ///
  /// In ru, this message translates to:
  /// **'Найти место'**
  String get searchHint;

  /// No description provided for @searchNeedsKey.
  ///
  /// In ru, this message translates to:
  /// **'Для поиска нужен ключ Google'**
  String get searchNeedsKey;

  /// No description provided for @notFound.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get notFound;

  /// No description provided for @linkHint.
  ///
  /// In ru, this message translates to:
  /// **'Ссылка Google Maps или «широта, долгота»'**
  String get linkHint;

  /// No description provided for @invalidLink.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось распознать ссылку'**
  String get invalidLink;

  /// No description provided for @coordSystemQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Откуда эти координаты?'**
  String get coordSystemQuestion;

  /// No description provided for @coordGcj.
  ///
  /// In ru, this message translates to:
  /// **'Google Maps (Китай)'**
  String get coordGcj;

  /// No description provided for @coordWgs.
  ///
  /// In ru, this message translates to:
  /// **'GPS / фото (WGS-84)'**
  String get coordWgs;

  /// No description provided for @nameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get nameLabel;

  /// No description provided for @newPlace.
  ///
  /// In ru, this message translates to:
  /// **'Новое место'**
  String get newPlace;

  /// No description provided for @category.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get category;

  /// No description provided for @catFactory.
  ///
  /// In ru, this message translates to:
  /// **'Фабрика'**
  String get catFactory;

  /// No description provided for @catBazaar.
  ///
  /// In ru, this message translates to:
  /// **'Рынок'**
  String get catBazaar;

  /// No description provided for @catMarket.
  ///
  /// In ru, this message translates to:
  /// **'Магазин'**
  String get catMarket;

  /// No description provided for @catRestaurant.
  ///
  /// In ru, this message translates to:
  /// **'Ресторан'**
  String get catRestaurant;

  /// No description provided for @catOffice.
  ///
  /// In ru, this message translates to:
  /// **'Офис'**
  String get catOffice;

  /// No description provided for @catOther.
  ///
  /// In ru, this message translates to:
  /// **'Другое'**
  String get catOther;

  /// No description provided for @visitDuration.
  ///
  /// In ru, this message translates to:
  /// **'Время на месте'**
  String get visitDuration;

  /// No description provided for @note.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get note;

  /// No description provided for @website.
  ///
  /// In ru, this message translates to:
  /// **'Сайт'**
  String get website;

  /// No description provided for @websiteHint.
  ///
  /// In ru, this message translates to:
  /// **'Адрес сайта (необязательно)'**
  String get websiteHint;

  /// No description provided for @openWebsite.
  ///
  /// In ru, this message translates to:
  /// **'Открыть сайт'**
  String get openWebsite;

  /// No description provided for @deleted.
  ///
  /// In ru, this message translates to:
  /// **'Удалено: {name}'**
  String deleted(String name);

  /// No description provided for @undo.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get undo;

  /// No description provided for @deleteAll.
  ///
  /// In ru, this message translates to:
  /// **'Удалить все места'**
  String get deleteAll;

  /// No description provided for @deleteAllConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить все места? Это нельзя отменить.'**
  String get deleteAllConfirm;

  /// No description provided for @address.
  ///
  /// In ru, this message translates to:
  /// **'Адрес'**
  String get address;

  /// No description provided for @emptyList.
  ///
  /// In ru, this message translates to:
  /// **'Мест пока нет. Начните с «Добавить место».'**
  String get emptyList;

  /// No description provided for @yourLocation.
  ///
  /// In ru, this message translates to:
  /// **'Ваше местоположение'**
  String get yourLocation;

  /// No description provided for @reasonNearestToYou.
  ///
  /// In ru, this message translates to:
  /// **'Ближе всего к вам'**
  String get reasonNearestToYou;

  /// No description provided for @reasonFirstInList.
  ///
  /// In ru, this message translates to:
  /// **'Первое в списке'**
  String get reasonFirstInList;

  /// No description provided for @reasonNearestNext.
  ///
  /// In ru, this message translates to:
  /// **'Ближе всего от «{prev}»'**
  String reasonNearestNext(String prev);

  /// No description provided for @reasonNext.
  ///
  /// In ru, this message translates to:
  /// **'Дальше от «{prev}»'**
  String reasonNext(String prev);

  /// No description provided for @warnNoApiKey.
  ///
  /// In ru, this message translates to:
  /// **'Нет ключа Google: время примерное'**
  String get warnNoApiKey;

  /// No description provided for @warnQuota.
  ///
  /// In ru, this message translates to:
  /// **'Лимит Google исчерпан: время примерное'**
  String get warnQuota;

  /// No description provided for @warnConnection.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи с Google: время примерное'**
  String get warnConnection;

  /// No description provided for @warnApiError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка Google: часть времени примерная'**
  String get warnApiError;

  /// No description provided for @warnNoLocation.
  ///
  /// In ru, this message translates to:
  /// **'Местоположение не найдено: начали с первого места'**
  String get warnNoLocation;

  /// No description provided for @warnFarFromStart.
  ///
  /// In ru, this message translates to:
  /// **'Вы не в Китае: начали с первого места'**
  String get warnFarFromStart;

  /// No description provided for @addSamplePlaces.
  ///
  /// In ru, this message translates to:
  /// **'Добавить тестовые места'**
  String get addSamplePlaces;

  /// No description provided for @errInvalidKey.
  ///
  /// In ru, this message translates to:
  /// **'Ключ Google не подходит'**
  String get errInvalidKey;

  /// No description provided for @errQuota.
  ///
  /// In ru, this message translates to:
  /// **'Лимит Google исчерпан'**
  String get errQuota;

  /// No description provided for @errNetwork.
  ///
  /// In ru, this message translates to:
  /// **'Нет связи'**
  String get errNetwork;

  /// No description provided for @errNoPlaces.
  ///
  /// In ru, this message translates to:
  /// **'Сначала добавьте места'**
  String get errNoPlaces;

  /// No description provided for @checkUpdate.
  ///
  /// In ru, this message translates to:
  /// **'Проверить обновление'**
  String get checkUpdate;

  /// No description provided for @currentVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия: {v}'**
  String currentVersion(String v);

  /// No description provided for @upToDate.
  ///
  /// In ru, this message translates to:
  /// **'У вас последняя версия'**
  String get upToDate;

  /// No description provided for @updateAvailable.
  ///
  /// In ru, this message translates to:
  /// **'Новая версия: {v}'**
  String updateAvailable(String v);

  /// No description provided for @downloadUpdate.
  ///
  /// In ru, this message translates to:
  /// **'Скачать'**
  String get downloadUpdate;

  /// No description provided for @downloading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка… {p}%'**
  String downloading(int p);

  /// No description provided for @updateError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось проверить обновление'**
  String get updateError;

  /// No description provided for @downloadError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось скачать'**
  String get downloadError;

  /// No description provided for @holdToDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удерживайте, чтобы удалить'**
  String get holdToDelete;

  /// No description provided for @deletedDone.
  ///
  /// In ru, this message translates to:
  /// **'Удалено'**
  String get deletedDone;

  /// No description provided for @placesSummary.
  ///
  /// In ru, this message translates to:
  /// **'{n} мест · {m} посещено'**
  String placesSummary(int n, int m);

  /// No description provided for @welcome.
  ///
  /// In ru, this message translates to:
  /// **'Добро пожаловать'**
  String get welcome;

  /// No description provided for @errAllVisited.
  ///
  /// In ru, this message translates to:
  /// **'Все места посещены'**
  String get errAllVisited;

  /// No description provided for @visited.
  ///
  /// In ru, this message translates to:
  /// **'Посещено'**
  String get visited;

  /// No description provided for @markVisited.
  ///
  /// In ru, this message translates to:
  /// **'Отметить посещённым'**
  String get markVisited;

  /// No description provided for @photos.
  ///
  /// In ru, this message translates to:
  /// **'Фото'**
  String get photos;

  /// No description provided for @takePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Снять'**
  String get takePhoto;

  /// No description provided for @fromGallery.
  ///
  /// In ru, this message translates to:
  /// **'Из галереи'**
  String get fromGallery;

  /// No description provided for @deletePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Удалить фото'**
  String get deletePhoto;

  /// No description provided for @errOther.
  ///
  /// In ru, this message translates to:
  /// **'Что-то пошло не так'**
  String get errOther;

  /// No description provided for @durMinutes.
  ///
  /// In ru, this message translates to:
  /// **'{m} мин'**
  String durMinutes(int m);

  /// No description provided for @durHoursMinutes.
  ///
  /// In ru, this message translates to:
  /// **'{h} ч {m} мин'**
  String durHoursMinutes(int h, int m);

  /// No description provided for @meters.
  ///
  /// In ru, this message translates to:
  /// **'{m} м'**
  String meters(int m);

  /// No description provided for @kilometers.
  ///
  /// In ru, this message translates to:
  /// **'{km} км'**
  String kilometers(String km);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru', 'tk'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
    case 'tk':
      return AppLocalizationsTk();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
