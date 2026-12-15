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
  /// **'Карта'**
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
  /// **'Нет ключа маршрутов: время примерное'**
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
  /// **'Ключ не подходит'**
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

  /// No description provided for @documents.
  ///
  /// In ru, this message translates to:
  /// **'Документы'**
  String get documents;

  /// No description provided for @addFile.
  ///
  /// In ru, this message translates to:
  /// **'Добавить файл'**
  String get addFile;

  /// No description provided for @files.
  ///
  /// In ru, this message translates to:
  /// **'Файлы'**
  String get files;

  /// No description provided for @filesEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Файлов нет'**
  String get filesEmpty;

  /// No description provided for @filterAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get filterAll;

  /// No description provided for @deleteFileConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить файл «{name}»?'**
  String deleteFileConfirm(String name);

  /// No description provided for @fileOpenError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть файл'**
  String get fileOpenError;

  /// No description provided for @filePassword.
  ///
  /// In ru, this message translates to:
  /// **'Файл защищён паролем'**
  String get filePassword;

  /// No description provided for @password.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get password;

  /// No description provided for @wrongPassword.
  ///
  /// In ru, this message translates to:
  /// **'Неверный пароль'**
  String get wrongPassword;

  /// No description provided for @open.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get open;

  /// No description provided for @search.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get search;

  /// No description provided for @loading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка…'**
  String get loading;

  /// No description provided for @catHotel.
  ///
  /// In ru, this message translates to:
  /// **'Гостиница'**
  String get catHotel;

  /// No description provided for @showAddress.
  ///
  /// In ru, this message translates to:
  /// **'Показать адрес'**
  String get showAddress;

  /// No description provided for @copyAddress.
  ///
  /// In ru, this message translates to:
  /// **'Копировать адрес'**
  String get copyAddress;

  /// No description provided for @copyCoords.
  ///
  /// In ru, this message translates to:
  /// **'Копировать координаты'**
  String get copyCoords;

  /// No description provided for @copied.
  ///
  /// In ru, this message translates to:
  /// **'Скопировано'**
  String get copied;

  /// No description provided for @phone.
  ///
  /// In ru, this message translates to:
  /// **'Телефон'**
  String get phone;

  /// No description provided for @nameEn.
  ///
  /// In ru, this message translates to:
  /// **'Название (англ.)'**
  String get nameEn;

  /// No description provided for @nameZh.
  ///
  /// In ru, this message translates to:
  /// **'Название (кит.)'**
  String get nameZh;

  /// No description provided for @addressEn.
  ///
  /// In ru, this message translates to:
  /// **'Адрес (англ.)'**
  String get addressEn;

  /// No description provided for @addressZh.
  ///
  /// In ru, this message translates to:
  /// **'Адрес (кит.)'**
  String get addressZh;

  /// No description provided for @namesAndAddresses.
  ///
  /// In ru, this message translates to:
  /// **'Названия и адреса'**
  String get namesAndAddresses;

  /// No description provided for @tripStart.
  ///
  /// In ru, this message translates to:
  /// **'Начало поездки'**
  String get tripStart;

  /// No description provided for @departure.
  ///
  /// In ru, this message translates to:
  /// **'Вылет'**
  String get departure;

  /// No description provided for @ashgabatAirport.
  ///
  /// In ru, this message translates to:
  /// **'Международный аэропорт Ашхабада'**
  String get ashgabatAirport;

  /// No description provided for @arrivalQuestion.
  ///
  /// In ru, this message translates to:
  /// **'В какой аэропорт Китая вы прилетаете?'**
  String get arrivalQuestion;

  /// No description provided for @airportSearchHint.
  ///
  /// In ru, this message translates to:
  /// **'Название, город или код (CAN)'**
  String get airportSearchHint;

  /// No description provided for @addByCoords.
  ///
  /// In ru, this message translates to:
  /// **'Добавить по координатам'**
  String get addByCoords;

  /// No description provided for @airportName.
  ///
  /// In ru, this message translates to:
  /// **'Название аэропорта'**
  String get airportName;

  /// No description provided for @firstQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Куда поедете сначала?'**
  String get firstQuestion;

  /// No description provided for @firstFromList.
  ///
  /// In ru, this message translates to:
  /// **'Из списка'**
  String get firstFromList;

  /// No description provided for @firstNewPlace.
  ///
  /// In ru, this message translates to:
  /// **'Новая гостиница или место'**
  String get firstNewPlace;

  /// No description provided for @firstOnMap.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать на карте'**
  String get firstOnMap;

  /// No description provided for @pickOnMapHint.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите на карту и удерживайте'**
  String get pickOnMapHint;

  /// No description provided for @later.
  ///
  /// In ru, this message translates to:
  /// **'Позже'**
  String get later;

  /// No description provided for @showOnMap.
  ///
  /// In ru, this message translates to:
  /// **'Показать на карте'**
  String get showOnMap;

  /// No description provided for @reasonFirstDestination.
  ///
  /// In ru, this message translates to:
  /// **'Ваше первое место назначения'**
  String get reasonFirstDestination;

  /// No description provided for @warnStartAirport.
  ///
  /// In ru, this message translates to:
  /// **'Местоположение неизвестно: начали с аэропорта'**
  String get warnStartAirport;

  /// No description provided for @locationWhyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ваше местоположение'**
  String get locationWhyTitle;

  /// No description provided for @locationWhy.
  ///
  /// In ru, this message translates to:
  /// **'Местоположение нужно только чтобы строить маршрут от того места, где вы сейчас. Оно никуда не отправляется.'**
  String get locationWhy;

  /// No description provided for @continueBtn.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get continueBtn;

  /// No description provided for @noPlacesYet.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет мест'**
  String get noPlacesYet;

  /// No description provided for @notChosen.
  ///
  /// In ru, this message translates to:
  /// **'Не выбрано'**
  String get notChosen;

  /// No description provided for @placeDetails.
  ///
  /// In ru, this message translates to:
  /// **'Подробнее'**
  String get placeDetails;

  /// No description provided for @showWholeRoute.
  ///
  /// In ru, this message translates to:
  /// **'Весь маршрут'**
  String get showWholeRoute;

  /// No description provided for @close.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get close;

  /// No description provided for @startChange.
  ///
  /// In ru, this message translates to:
  /// **'Изменить начало'**
  String get startChange;

  /// No description provided for @startTitle.
  ///
  /// In ru, this message translates to:
  /// **'Откуда начать маршрут?'**
  String get startTitle;

  /// No description provided for @startFromGps.
  ///
  /// In ru, this message translates to:
  /// **'Местоположение телефона'**
  String get startFromGps;

  /// No description provided for @chosenStart.
  ///
  /// In ru, this message translates to:
  /// **'Выбранная точка'**
  String get chosenStart;

  /// No description provided for @searchGoogle.
  ///
  /// In ru, this message translates to:
  /// **'Искать в Google'**
  String get searchGoogle;

  /// No description provided for @addFromLibrary.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать из библиотеки'**
  String get addFromLibrary;

  /// No description provided for @unlinkFile.
  ///
  /// In ru, this message translates to:
  /// **'Отвязать от места'**
  String get unlinkFile;

  /// No description provided for @library.
  ///
  /// In ru, this message translates to:
  /// **'Библиотека'**
  String get library;

  /// No description provided for @mapTab.
  ///
  /// In ru, this message translates to:
  /// **'Карта'**
  String get mapTab;

  /// No description provided for @addDocument.
  ///
  /// In ru, this message translates to:
  /// **'Добавить документ'**
  String get addDocument;

  /// No description provided for @librarySearchHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск документов'**
  String get librarySearchHint;

  /// No description provided for @contentCategories.
  ///
  /// In ru, this message translates to:
  /// **'Категории'**
  String get contentCategories;

  /// No description provided for @recentlyAdded.
  ///
  /// In ru, this message translates to:
  /// **'Недавно добавленные'**
  String get recentlyAdded;

  /// No description provided for @recentlyOpened.
  ///
  /// In ru, this message translates to:
  /// **'Недавно открытые'**
  String get recentlyOpened;

  /// No description provided for @favorites.
  ///
  /// In ru, this message translates to:
  /// **'Избранное'**
  String get favorites;

  /// No description provided for @allDocuments.
  ///
  /// In ru, this message translates to:
  /// **'Все документы'**
  String get allDocuments;

  /// No description provided for @gridView.
  ///
  /// In ru, this message translates to:
  /// **'Сеткой'**
  String get gridView;

  /// No description provided for @listView.
  ///
  /// In ru, this message translates to:
  /// **'Списком'**
  String get listView;

  /// No description provided for @sortBy.
  ///
  /// In ru, this message translates to:
  /// **'Сортировка'**
  String get sortBy;

  /// No description provided for @sortName.
  ///
  /// In ru, this message translates to:
  /// **'По названию'**
  String get sortName;

  /// No description provided for @sortAdded.
  ///
  /// In ru, this message translates to:
  /// **'По дате добавления'**
  String get sortAdded;

  /// No description provided for @sortOpened.
  ///
  /// In ru, this message translates to:
  /// **'Недавно открытые'**
  String get sortOpened;

  /// No description provided for @sortSize.
  ///
  /// In ru, this message translates to:
  /// **'По размеру'**
  String get sortSize;

  /// No description provided for @sortCategory.
  ///
  /// In ru, this message translates to:
  /// **'По категории'**
  String get sortCategory;

  /// No description provided for @filterRecent.
  ///
  /// In ru, this message translates to:
  /// **'За 7 дней'**
  String get filterRecent;

  /// No description provided for @libraryEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Библиотека пуста. Начните с «Добавить документ»'**
  String get libraryEmpty;

  /// No description provided for @catCompany.
  ///
  /// In ru, this message translates to:
  /// **'Профили компаний'**
  String get catCompany;

  /// No description provided for @catCatalog.
  ///
  /// In ru, this message translates to:
  /// **'Каталоги продукции'**
  String get catCatalog;

  /// No description provided for @catPrices.
  ///
  /// In ru, this message translates to:
  /// **'Прайс-листы и предложения'**
  String get catPrices;

  /// No description provided for @catContracts.
  ///
  /// In ru, this message translates to:
  /// **'Договоры и соглашения'**
  String get catContracts;

  /// No description provided for @catTechnical.
  ///
  /// In ru, this message translates to:
  /// **'Техническая документация'**
  String get catTechnical;

  /// No description provided for @catFinancial.
  ///
  /// In ru, this message translates to:
  /// **'Финансовые документы'**
  String get catFinancial;

  /// No description provided for @catTravel.
  ///
  /// In ru, this message translates to:
  /// **'Документы для поездки'**
  String get catTravel;

  /// No description provided for @manageCategories.
  ///
  /// In ru, this message translates to:
  /// **'Управление категориями'**
  String get manageCategories;

  /// No description provided for @newCategory.
  ///
  /// In ru, this message translates to:
  /// **'Новая категория'**
  String get newCategory;

  /// No description provided for @categoryName.
  ///
  /// In ru, this message translates to:
  /// **'Название категории'**
  String get categoryName;

  /// No description provided for @rename.
  ///
  /// In ru, this message translates to:
  /// **'Переименовать'**
  String get rename;

  /// No description provided for @deleteCategoryConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить категорию «{name}»? Документы перейдут в «Другое».'**
  String deleteCategoryConfirm(String name);

  /// No description provided for @openDocument.
  ///
  /// In ru, this message translates to:
  /// **'Открыть документ'**
  String get openDocument;

  /// No description provided for @editInfo.
  ///
  /// In ru, this message translates to:
  /// **'Изменить информацию'**
  String get editInfo;

  /// No description provided for @addFavorite.
  ///
  /// In ru, this message translates to:
  /// **'В избранное'**
  String get addFavorite;

  /// No description provided for @removeFavorite.
  ///
  /// In ru, this message translates to:
  /// **'Убрать из избранного'**
  String get removeFavorite;

  /// No description provided for @linkToPlace.
  ///
  /// In ru, this message translates to:
  /// **'Привязать к месту'**
  String get linkToPlace;

  /// No description provided for @deleteDocument.
  ///
  /// In ru, this message translates to:
  /// **'Удалить документ'**
  String get deleteDocument;

  /// No description provided for @deleteDocConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить «{name}» из библиотеки навсегда? Все привязки к местам тоже будут удалены.'**
  String deleteDocConfirm(String name);

  /// No description provided for @fieldTitle.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get fieldTitle;

  /// No description provided for @fieldDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get fieldDescription;

  /// No description provided for @fieldTags.
  ///
  /// In ru, this message translates to:
  /// **'Теги (через запятую)'**
  String get fieldTags;

  /// No description provided for @fieldCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get fieldCategory;

  /// No description provided for @fieldFormat.
  ///
  /// In ru, this message translates to:
  /// **'Формат'**
  String get fieldFormat;

  /// No description provided for @fieldSize.
  ///
  /// In ru, this message translates to:
  /// **'Размер'**
  String get fieldSize;

  /// No description provided for @fieldAdded.
  ///
  /// In ru, this message translates to:
  /// **'Дата добавления'**
  String get fieldAdded;

  /// No description provided for @fieldFileName.
  ///
  /// In ru, this message translates to:
  /// **'Имя файла'**
  String get fieldFileName;

  /// No description provided for @linkedPlaces.
  ///
  /// In ru, this message translates to:
  /// **'Связанные места'**
  String get linkedPlaces;

  /// No description provided for @noLinkedPlaces.
  ///
  /// In ru, this message translates to:
  /// **'Не привязан к местам'**
  String get noLinkedPlaces;

  /// No description provided for @noPlacesToLink.
  ///
  /// In ru, this message translates to:
  /// **'Нет мест для привязки'**
  String get noPlacesToLink;

  /// No description provided for @lastOpenedOn.
  ///
  /// In ru, this message translates to:
  /// **'Открыт: {date}'**
  String lastOpenedOn(String date);

  /// No description provided for @tags.
  ///
  /// In ru, this message translates to:
  /// **'Теги'**
  String get tags;

  /// No description provided for @continuePage.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить: стр. {n}'**
  String continuePage(int n);

  /// No description provided for @continueSlide.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить: слайд {n}'**
  String continueSlide(int n);

  /// No description provided for @storageTitle.
  ///
  /// In ru, this message translates to:
  /// **'Хранилище документов'**
  String get storageTitle;

  /// No description provided for @storageCount.
  ///
  /// In ru, this message translates to:
  /// **'Документов'**
  String get storageCount;

  /// No description provided for @storageUsed.
  ///
  /// In ru, this message translates to:
  /// **'Занято'**
  String get storageUsed;

  /// No description provided for @storageMissing.
  ///
  /// In ru, this message translates to:
  /// **'Файлы не найдены: {n}'**
  String storageMissing(int n);

  /// No description provided for @regionPlaces.
  ///
  /// In ru, this message translates to:
  /// **'Сохранённых мест: {n}'**
  String regionPlaces(int n);

  /// No description provided for @regionNoPlaces.
  ///
  /// In ru, this message translates to:
  /// **'В этой провинции нет сохранённых мест'**
  String get regionNoPlaces;

  /// No description provided for @showPlaces.
  ///
  /// In ru, this message translates to:
  /// **'Показать места'**
  String get showPlaces;

  /// No description provided for @hidePlaces.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть места'**
  String get hidePlaces;

  /// No description provided for @myLocationBtn.
  ///
  /// In ru, this message translates to:
  /// **'Моё местоположение'**
  String get myLocationBtn;

  /// No description provided for @wholeChina.
  ///
  /// In ru, this message translates to:
  /// **'Весь Китай'**
  String get wholeChina;

  /// No description provided for @compassNorth.
  ///
  /// In ru, this message translates to:
  /// **'Повернуть на север'**
  String get compassNorth;

  /// No description provided for @locationUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось определить местоположение'**
  String get locationUnavailable;

  /// No description provided for @mapSearchHint.
  ///
  /// In ru, this message translates to:
  /// **'Провинция, город или место'**
  String get mapSearchHint;

  /// No description provided for @hitPlace.
  ///
  /// In ru, this message translates to:
  /// **'Сохранённое место'**
  String get hitPlace;

  /// No description provided for @hitProvince.
  ///
  /// In ru, this message translates to:
  /// **'Провинция'**
  String get hitProvince;

  /// No description provided for @hitCity.
  ///
  /// In ru, this message translates to:
  /// **'Город'**
  String get hitCity;

  /// No description provided for @sheetSummary.
  ///
  /// In ru, this message translates to:
  /// **'Осталось {remaining} · посещено {visited}'**
  String sheetSummary(int remaining, int visited);

  /// No description provided for @routeTotal.
  ///
  /// In ru, this message translates to:
  /// **'Маршрут: {text}'**
  String routeTotal(String text);

  /// No description provided for @qaTab.
  ///
  /// In ru, this message translates to:
  /// **'Вопросы'**
  String get qaTab;

  /// No description provided for @qaSearchHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск вопросов'**
  String get qaSearchHint;

  /// No description provided for @qaAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить вопрос'**
  String get qaAdd;

  /// No description provided for @qaEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Вопросов пока нет. Нажмите «Добавить вопрос» и напишите свой.'**
  String get qaEmpty;

  /// No description provided for @qaNoGroup.
  ///
  /// In ru, this message translates to:
  /// **'Без группы'**
  String get qaNoGroup;

  /// No description provided for @qaGroups.
  ///
  /// In ru, this message translates to:
  /// **'Группы'**
  String get qaGroups;

  /// No description provided for @qaManageGroups.
  ///
  /// In ru, this message translates to:
  /// **'Управление группами'**
  String get qaManageGroups;

  /// No description provided for @qaNewGroup.
  ///
  /// In ru, this message translates to:
  /// **'Новая группа'**
  String get qaNewGroup;

  /// No description provided for @qaEditGroup.
  ///
  /// In ru, this message translates to:
  /// **'Изменить группу'**
  String get qaEditGroup;

  /// No description provided for @qaGroupName.
  ///
  /// In ru, this message translates to:
  /// **'Название группы'**
  String get qaGroupName;

  /// No description provided for @qaGroupsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Групп пока нет'**
  String get qaGroupsEmpty;

  /// No description provided for @qaDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get qaDescription;

  /// No description provided for @qaDeleteGroupConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить группу «{name}»? Вопросы останутся без группы.'**
  String qaDeleteGroupConfirm(String name);

  /// No description provided for @qaNewQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Новый вопрос'**
  String get qaNewQuestion;

  /// No description provided for @qaEditQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Изменить вопрос'**
  String get qaEditQuestion;

  /// No description provided for @qaQuestionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос'**
  String get qaQuestionTitle;

  /// No description provided for @qaAnswerType.
  ///
  /// In ru, this message translates to:
  /// **'Тип ответа'**
  String get qaAnswerType;

  /// No description provided for @typeYesNo.
  ///
  /// In ru, this message translates to:
  /// **'Да / Нет'**
  String get typeYesNo;

  /// No description provided for @typeShortText.
  ///
  /// In ru, this message translates to:
  /// **'Короткий текст'**
  String get typeShortText;

  /// No description provided for @typeLongText.
  ///
  /// In ru, this message translates to:
  /// **'Длинный текст'**
  String get typeLongText;

  /// No description provided for @typeNumber.
  ///
  /// In ru, this message translates to:
  /// **'Число'**
  String get typeNumber;

  /// No description provided for @typeSingleChoice.
  ///
  /// In ru, this message translates to:
  /// **'Один вариант'**
  String get typeSingleChoice;

  /// No description provided for @typeMultiChoice.
  ///
  /// In ru, this message translates to:
  /// **'Несколько вариантов'**
  String get typeMultiChoice;

  /// No description provided for @typeDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get typeDate;

  /// No description provided for @qaOptions.
  ///
  /// In ru, this message translates to:
  /// **'Варианты'**
  String get qaOptions;

  /// No description provided for @qaAddOption.
  ///
  /// In ru, this message translates to:
  /// **'Добавить вариант'**
  String get qaAddOption;

  /// No description provided for @qaOptionN.
  ///
  /// In ru, this message translates to:
  /// **'Вариант {n}'**
  String qaOptionN(int n);

  /// No description provided for @qaGroup.
  ///
  /// In ru, this message translates to:
  /// **'Группа'**
  String get qaGroup;

  /// No description provided for @qaTags.
  ///
  /// In ru, this message translates to:
  /// **'Теги'**
  String get qaTags;

  /// No description provided for @qaTagsHint.
  ///
  /// In ru, this message translates to:
  /// **'Через запятую: цена, образец'**
  String get qaTagsHint;

  /// No description provided for @qaPriority.
  ///
  /// In ru, this message translates to:
  /// **'Приоритет'**
  String get qaPriority;

  /// No description provided for @prioNone.
  ///
  /// In ru, this message translates to:
  /// **'Нет'**
  String get prioNone;

  /// No description provided for @prioLow.
  ///
  /// In ru, this message translates to:
  /// **'Низкий'**
  String get prioLow;

  /// No description provided for @prioMedium.
  ///
  /// In ru, this message translates to:
  /// **'Средний'**
  String get prioMedium;

  /// No description provided for @prioHigh.
  ///
  /// In ru, this message translates to:
  /// **'Высокий'**
  String get prioHigh;

  /// No description provided for @qaRequired.
  ///
  /// In ru, this message translates to:
  /// **'Обязательный'**
  String get qaRequired;

  /// No description provided for @qaTitleRequired.
  ///
  /// In ru, this message translates to:
  /// **'Введите вопрос'**
  String get qaTitleRequired;

  /// No description provided for @qaOptionsMin.
  ///
  /// In ru, this message translates to:
  /// **'Нужно минимум 2 варианта'**
  String get qaOptionsMin;

  /// No description provided for @qaDuplicate.
  ///
  /// In ru, this message translates to:
  /// **'Дублировать'**
  String get qaDuplicate;

  /// No description provided for @qaEdit.
  ///
  /// In ru, this message translates to:
  /// **'Изменить'**
  String get qaEdit;

  /// No description provided for @qaDeleteQuestionConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить вопрос? Он будет убран со всех мест; ответы прошлых визитов сохранятся.'**
  String get qaDeleteQuestionConfirm;

  /// No description provided for @qaUsedIn.
  ///
  /// In ru, this message translates to:
  /// **'Мест: {n}'**
  String qaUsedIn(int n);

  /// No description provided for @lqQuestions.
  ///
  /// In ru, this message translates to:
  /// **'Вопросы этого места'**
  String get lqQuestions;

  /// No description provided for @lqEmpty.
  ///
  /// In ru, this message translates to:
  /// **'К этому месту ещё не добавлены вопросы. Выберите из библиотеки или напишите новый.'**
  String get lqEmpty;

  /// No description provided for @lqPick.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать из библиотеки'**
  String get lqPick;

  /// No description provided for @lqPickAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить ({n})'**
  String lqPickAdd(int n);

  /// No description provided for @lqPickEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В библиотеке нет вопросов для добавления'**
  String get lqPickEmpty;

  /// No description provided for @lqNewOnly.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос только для этого места'**
  String get lqNewOnly;

  /// No description provided for @lqEditOnly.
  ///
  /// In ru, this message translates to:
  /// **'Изменить только для этого места'**
  String get lqEditOnly;

  /// No description provided for @lqRemove.
  ///
  /// In ru, this message translates to:
  /// **'Убрать с этого места'**
  String get lqRemove;

  /// No description provided for @lqOnlyHere.
  ///
  /// In ru, this message translates to:
  /// **'Только здесь'**
  String get lqOnlyHere;

  /// No description provided for @lqStart.
  ///
  /// In ru, this message translates to:
  /// **'Начать визит'**
  String get lqStart;

  /// No description provided for @lqPlan.
  ///
  /// In ru, this message translates to:
  /// **'Запланировать'**
  String get lqPlan;

  /// No description provided for @lqVisits.
  ///
  /// In ru, this message translates to:
  /// **'Визиты'**
  String get lqVisits;

  /// No description provided for @lqNoVisits.
  ///
  /// In ru, this message translates to:
  /// **'Визитов пока нет'**
  String get lqNoVisits;

  /// No description provided for @visitTitleLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название (необязательно)'**
  String get visitTitleLabel;

  /// No description provided for @visitDateLabel.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get visitDateLabel;

  /// No description provided for @visitUntitled.
  ///
  /// In ru, this message translates to:
  /// **'Визит'**
  String get visitUntitled;

  /// No description provided for @visitDeleteConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить визит? Ответы и фото будут удалены; документы библиотеки останутся.'**
  String get visitDeleteConfirm;

  /// No description provided for @statusPlanned.
  ///
  /// In ru, this message translates to:
  /// **'Запланирован'**
  String get statusPlanned;

  /// No description provided for @statusInProgress.
  ///
  /// In ru, this message translates to:
  /// **'В процессе'**
  String get statusInProgress;

  /// No description provided for @statusCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Завершён'**
  String get statusCompleted;

  /// No description provided for @statusCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменён'**
  String get statusCancelled;

  /// No description provided for @placeQaSummary.
  ///
  /// In ru, this message translates to:
  /// **'Вопросов: {q} · визитов: {v}'**
  String placeQaSummary(int q, int v);

  /// No description provided for @visitBegin.
  ///
  /// In ru, this message translates to:
  /// **'Начать'**
  String get visitBegin;

  /// No description provided for @visitComplete.
  ///
  /// In ru, this message translates to:
  /// **'Завершить визит'**
  String get visitComplete;

  /// No description provided for @visitCompleteConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Без ответа обязательных вопросов: {n}. Всё равно завершить?'**
  String visitCompleteConfirm(int n);

  /// No description provided for @visitCompleteAnyway.
  ///
  /// In ru, this message translates to:
  /// **'Завершить'**
  String get visitCompleteAnyway;

  /// No description provided for @visitNotes.
  ///
  /// In ru, this message translates to:
  /// **'Заметки по визиту'**
  String get visitNotes;

  /// No description provided for @visitSaved.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено'**
  String get visitSaved;

  /// No description provided for @visitRequiredLeft.
  ///
  /// In ru, this message translates to:
  /// **'Осталось обязательных: {n}'**
  String visitRequiredLeft(int n);

  /// No description provided for @visitNoQuestions.
  ///
  /// In ru, this message translates to:
  /// **'В этом визите нет вопросов'**
  String get visitNoQuestions;

  /// No description provided for @visitStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get visitStatus;

  /// No description provided for @visitEdit.
  ///
  /// In ru, this message translates to:
  /// **'Изменить визит'**
  String get visitEdit;

  /// No description provided for @answerYes.
  ///
  /// In ru, this message translates to:
  /// **'Да'**
  String get answerYes;

  /// No description provided for @answerNo.
  ///
  /// In ru, this message translates to:
  /// **'Нет'**
  String get answerNo;

  /// No description provided for @answerNa.
  ///
  /// In ru, this message translates to:
  /// **'Неприменимо'**
  String get answerNa;

  /// No description provided for @answerTextHint.
  ///
  /// In ru, this message translates to:
  /// **'Ответ'**
  String get answerTextHint;

  /// No description provided for @answerUnit.
  ///
  /// In ru, this message translates to:
  /// **'Единица'**
  String get answerUnit;

  /// No description provided for @answerNumberInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Введите число'**
  String get answerNumberInvalid;

  /// No description provided for @answerPickDate.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать дату'**
  String get answerPickDate;

  /// No description provided for @answerNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get answerNote;

  /// No description provided for @followUp.
  ///
  /// In ru, this message translates to:
  /// **'Требует уточнения'**
  String get followUp;

  /// No description provided for @followUpDate.
  ///
  /// In ru, this message translates to:
  /// **'Срок'**
  String get followUpDate;

  /// No description provided for @followUpNote.
  ///
  /// In ru, this message translates to:
  /// **'Что сделать'**
  String get followUpNote;

  /// No description provided for @followUpDone.
  ///
  /// In ru, this message translates to:
  /// **'Выполнено'**
  String get followUpDone;

  /// No description provided for @attachDoc.
  ///
  /// In ru, this message translates to:
  /// **'Прикрепить документ'**
  String get attachDoc;

  /// No description provided for @attachNewDoc.
  ///
  /// In ru, this message translates to:
  /// **'Добавить новый документ'**
  String get attachNewDoc;

  /// No description provided for @docMissing.
  ///
  /// In ru, this message translates to:
  /// **'Документ не найден'**
  String get docMissing;

  /// No description provided for @removeAttachment.
  ///
  /// In ru, this message translates to:
  /// **'Убрать'**
  String get removeAttachment;

  /// No description provided for @qaTabFollowUps.
  ///
  /// In ru, this message translates to:
  /// **'Ожидающие'**
  String get qaTabFollowUps;

  /// No description provided for @qaVisitSearchHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск по ответам, заметкам, местам'**
  String get qaVisitSearchHint;

  /// No description provided for @qaNoFollowUps.
  ///
  /// In ru, this message translates to:
  /// **'Нет ожидающих задач'**
  String get qaNoFollowUps;

  /// No description provided for @sumAnswered.
  ///
  /// In ru, this message translates to:
  /// **'Отвечено: {n}'**
  String sumAnswered(int n);

  /// No description provided for @sumNa.
  ///
  /// In ru, this message translates to:
  /// **'Неприменимо: {n}'**
  String sumNa(int n);

  /// No description provided for @sumUnanswered.
  ///
  /// In ru, this message translates to:
  /// **'Без ответа: {n}'**
  String sumUnanswered(int n);

  /// No description provided for @sumFollowUps.
  ///
  /// In ru, this message translates to:
  /// **'Уточнить: {n}'**
  String sumFollowUps(int n);

  /// No description provided for @sumPhotos.
  ///
  /// In ru, this message translates to:
  /// **'Фото: {n}'**
  String sumPhotos(int n);

  /// No description provided for @sumDocs.
  ///
  /// In ru, this message translates to:
  /// **'Документы: {n}'**
  String sumDocs(int n);

  /// No description provided for @compareTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сравнить'**
  String get compareTitle;

  /// No description provided for @comparePick.
  ///
  /// In ru, this message translates to:
  /// **'С каким визитом сравнить?'**
  String get comparePick;

  /// No description provided for @compareNoOther.
  ///
  /// In ru, this message translates to:
  /// **'Других визитов в этом месте нет'**
  String get compareNoOther;

  /// No description provided for @compareChanged.
  ///
  /// In ru, this message translates to:
  /// **'Изменилось'**
  String get compareChanged;

  /// No description provided for @visitLocked.
  ///
  /// In ru, this message translates to:
  /// **'Визит закрыт: чтобы изменить ответы, откройте его снова'**
  String get visitLocked;

  /// No description provided for @visitReopen.
  ///
  /// In ru, this message translates to:
  /// **'Открыть снова'**
  String get visitReopen;

  /// No description provided for @qaArchive.
  ///
  /// In ru, this message translates to:
  /// **'Архив'**
  String get qaArchive;

  /// No description provided for @qaArchiveEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В архиве нет вопросов'**
  String get qaArchiveEmpty;

  /// No description provided for @qaRestore.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить'**
  String get qaRestore;

  /// No description provided for @compareSamePlace.
  ///
  /// In ru, this message translates to:
  /// **'Это место'**
  String get compareSamePlace;

  /// No description provided for @compareOtherPlaces.
  ///
  /// In ru, this message translates to:
  /// **'Другие места'**
  String get compareOtherPlaces;

  /// No description provided for @whatsNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Обновлено до {v}: что нового'**
  String whatsNewTitle(String v);

  /// No description provided for @updateNow.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get updateNow;

  /// No description provided for @procTab.
  ///
  /// In ru, this message translates to:
  /// **'Закупки'**
  String get procTab;

  /// No description provided for @procAddProject.
  ///
  /// In ru, this message translates to:
  /// **'Добавить проект'**
  String get procAddProject;

  /// No description provided for @procNewProject.
  ///
  /// In ru, this message translates to:
  /// **'Новый проект'**
  String get procNewProject;

  /// No description provided for @procEditProject.
  ///
  /// In ru, this message translates to:
  /// **'Изменить проект'**
  String get procEditProject;

  /// No description provided for @procEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Проектов пока нет. Нажмите «Добавить проект»'**
  String get procEmpty;

  /// No description provided for @procArchivedEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В архиве нет проектов'**
  String get procArchivedEmpty;

  /// No description provided for @procActive.
  ///
  /// In ru, this message translates to:
  /// **'Активные'**
  String get procActive;

  /// No description provided for @procName.
  ///
  /// In ru, this message translates to:
  /// **'Название проекта'**
  String get procName;

  /// No description provided for @procRef.
  ///
  /// In ru, this message translates to:
  /// **'Номер проекта'**
  String get procRef;

  /// No description provided for @procDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get procDescription;

  /// No description provided for @procDeadline.
  ///
  /// In ru, this message translates to:
  /// **'Срок'**
  String get procDeadline;

  /// No description provided for @procNoDeadline.
  ///
  /// In ru, this message translates to:
  /// **'Без срока'**
  String get procNoDeadline;

  /// No description provided for @procCreated.
  ///
  /// In ru, this message translates to:
  /// **'Создан: {d}'**
  String procCreated(String d);

  /// No description provided for @procStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get procStatus;

  /// No description provided for @procArchive.
  ///
  /// In ru, this message translates to:
  /// **'В архив'**
  String get procArchive;

  /// No description provided for @procStatusDraft.
  ///
  /// In ru, this message translates to:
  /// **'Черновик'**
  String get procStatusDraft;

  /// No description provided for @procStatusPreparation.
  ///
  /// In ru, this message translates to:
  /// **'Подготовка'**
  String get procStatusPreparation;

  /// No description provided for @procStatusEvaluation.
  ///
  /// In ru, this message translates to:
  /// **'Оценка поставщиков'**
  String get procStatusEvaluation;

  /// No description provided for @procStatusComparison.
  ///
  /// In ru, this message translates to:
  /// **'Сравнение'**
  String get procStatusComparison;

  /// No description provided for @procStatusDecisionPending.
  ///
  /// In ru, this message translates to:
  /// **'Ожидает решения'**
  String get procStatusDecisionPending;

  /// No description provided for @procStatusCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Завершён'**
  String get procStatusCompleted;

  /// No description provided for @procStatusArchived.
  ///
  /// In ru, this message translates to:
  /// **'В архиве'**
  String get procStatusArchived;

  /// No description provided for @procCompany.
  ///
  /// In ru, this message translates to:
  /// **'Компания'**
  String get procCompany;

  /// No description provided for @coName.
  ///
  /// In ru, this message translates to:
  /// **'Название компании'**
  String get coName;

  /// No description provided for @coEmail.
  ///
  /// In ru, this message translates to:
  /// **'Эл. почта'**
  String get coEmail;

  /// No description provided for @coLogo.
  ///
  /// In ru, this message translates to:
  /// **'Логотип'**
  String get coLogo;

  /// No description provided for @coLogoPick.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать логотип'**
  String get coLogoPick;

  /// No description provided for @coLogoRemove.
  ///
  /// In ru, this message translates to:
  /// **'Удалить логотип'**
  String get coLogoRemove;

  /// No description provided for @coHint.
  ///
  /// In ru, this message translates to:
  /// **'Эти данные используются в отчётах Word, Excel и PowerPoint'**
  String get coHint;

  /// No description provided for @procLines.
  ///
  /// In ru, this message translates to:
  /// **'Линии'**
  String get procLines;

  /// No description provided for @procAddLine.
  ///
  /// In ru, this message translates to:
  /// **'Добавить линию'**
  String get procAddLine;

  /// No description provided for @procNewLine.
  ///
  /// In ru, this message translates to:
  /// **'Новая линия'**
  String get procNewLine;

  /// No description provided for @procEditLine.
  ///
  /// In ru, this message translates to:
  /// **'Изменить линию'**
  String get procEditLine;

  /// No description provided for @procLinesEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Линий пока нет'**
  String get procLinesEmpty;

  /// No description provided for @procArchivedLines.
  ///
  /// In ru, this message translates to:
  /// **'Линии в архиве ({n})'**
  String procArchivedLines(int n);

  /// No description provided for @procLocked.
  ///
  /// In ru, this message translates to:
  /// **'Проект завершён или в архиве: состав поставщиков не меняется'**
  String get procLocked;

  /// No description provided for @lineName.
  ///
  /// In ru, this message translates to:
  /// **'Название линии'**
  String get lineName;

  /// No description provided for @lineRequirements.
  ///
  /// In ru, this message translates to:
  /// **'Технические требования'**
  String get lineRequirements;

  /// No description provided for @lineCapacity.
  ///
  /// In ru, this message translates to:
  /// **'Целевая производительность'**
  String get lineCapacity;

  /// No description provided for @lineBudget.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет'**
  String get lineBudget;

  /// No description provided for @lineCurrency.
  ///
  /// In ru, this message translates to:
  /// **'Валюта'**
  String get lineCurrency;

  /// No description provided for @lineDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить линию'**
  String get lineDelete;

  /// No description provided for @lineDeleteConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить линию «{name}»? Поставщики будут убраны из линии ({n}); их карточки останутся в списке поставщиков.'**
  String lineDeleteConfirm(String name, int n);

  /// No description provided for @lineArchivedNote.
  ///
  /// In ru, this message translates to:
  /// **'Эта линия в архиве'**
  String get lineArchivedNote;

  /// No description provided for @suppliers.
  ///
  /// In ru, this message translates to:
  /// **'Поставщики'**
  String get suppliers;

  /// No description provided for @supAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить поставщика'**
  String get supAdd;

  /// No description provided for @supNew.
  ///
  /// In ru, this message translates to:
  /// **'Новый поставщик'**
  String get supNew;

  /// No description provided for @supEdit.
  ///
  /// In ru, this message translates to:
  /// **'Изменить поставщика'**
  String get supEdit;

  /// No description provided for @supEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Поставщиков пока нет'**
  String get supEmpty;

  /// No description provided for @supArchivedEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В архиве нет поставщиков'**
  String get supArchivedEmpty;

  /// No description provided for @supSearchHint.
  ///
  /// In ru, this message translates to:
  /// **'Найти поставщика'**
  String get supSearchHint;

  /// No description provided for @supLineEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В этой линии пока нет поставщиков'**
  String get supLineEmpty;

  /// No description provided for @supNameZh.
  ///
  /// In ru, this message translates to:
  /// **'Название на китайском'**
  String get supNameZh;

  /// No description provided for @supNameEn.
  ///
  /// In ru, this message translates to:
  /// **'Название на английском'**
  String get supNameEn;

  /// No description provided for @supAddressZh.
  ///
  /// In ru, this message translates to:
  /// **'Адрес на китайском'**
  String get supAddressZh;

  /// No description provided for @supAddressEn.
  ///
  /// In ru, this message translates to:
  /// **'Адрес на английском'**
  String get supAddressEn;

  /// No description provided for @supCountry.
  ///
  /// In ru, this message translates to:
  /// **'Страна'**
  String get supCountry;

  /// No description provided for @supCity.
  ///
  /// In ru, this message translates to:
  /// **'Город'**
  String get supCity;

  /// No description provided for @supContact.
  ///
  /// In ru, this message translates to:
  /// **'Контактное лицо'**
  String get supContact;

  /// No description provided for @supPosition.
  ///
  /// In ru, this message translates to:
  /// **'Должность'**
  String get supPosition;

  /// No description provided for @supPlace.
  ///
  /// In ru, this message translates to:
  /// **'Место на карте'**
  String get supPlace;

  /// No description provided for @supNoPlace.
  ///
  /// In ru, this message translates to:
  /// **'Не привязано'**
  String get supNoPlace;

  /// No description provided for @supInOtherLine.
  ///
  /// In ru, this message translates to:
  /// **'Этот поставщик уже участвует в линии «{line}» этого проекта. В одном проекте поставщик может быть только в одной линии.'**
  String supInOtherLine(String line);

  /// No description provided for @supInLineShort.
  ///
  /// In ru, this message translates to:
  /// **'Уже в линии: {line}'**
  String supInLineShort(String line);

  /// No description provided for @supRemoveConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Убрать «{name}» из этой линии? Карточка поставщика останется.'**
  String supRemoveConfirm(String name);

  /// No description provided for @supUsage.
  ///
  /// In ru, this message translates to:
  /// **'Участвует в линиях'**
  String get supUsage;

  /// No description provided for @supNotUsed.
  ///
  /// In ru, this message translates to:
  /// **'Не участвует ни в одной линии'**
  String get supNotUsed;

  /// No description provided for @supDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить поставщика'**
  String get supDelete;

  /// No description provided for @supDeleteConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить поставщика «{name}»?'**
  String supDeleteConfirm(String name);

  /// No description provided for @supInUse.
  ///
  /// In ru, this message translates to:
  /// **'Поставщик участвует в линиях, удалить нельзя. Можно отправить в архив.'**
  String get supInUse;

  /// No description provided for @supCount.
  ///
  /// In ru, this message translates to:
  /// **'Поставщиков: {n}'**
  String supCount(int n);

  /// No description provided for @formTitle.
  ///
  /// In ru, this message translates to:
  /// **'Опросный лист'**
  String get formTitle;

  /// No description provided for @formEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В опросном листе пока нет вопросов'**
  String get formEmpty;

  /// No description provided for @formPublish.
  ///
  /// In ru, this message translates to:
  /// **'Утвердить версию'**
  String get formPublish;

  /// No description provided for @formPublishConfirm.
  ///
  /// In ru, this message translates to:
  /// **'После утверждения версия {n} не меняется. Все поставщики этой линии получат эту версию. Продолжить?'**
  String formPublishConfirm(int n);

  /// No description provided for @formDraftBanner.
  ///
  /// In ru, this message translates to:
  /// **'Версия {n} — черновик (ещё не утверждена)'**
  String formDraftBanner(int n);

  /// No description provided for @formCurrent.
  ///
  /// In ru, this message translates to:
  /// **'Действующая версия: {n} ({d})'**
  String formCurrent(int n, String d);

  /// No description provided for @formNoVersion.
  ///
  /// In ru, this message translates to:
  /// **'Утверждённой версии пока нет'**
  String get formNoVersion;

  /// No description provided for @formDiscard.
  ///
  /// In ru, this message translates to:
  /// **'Отменить черновик'**
  String get formDiscard;

  /// No description provided for @formVersions.
  ///
  /// In ru, this message translates to:
  /// **'Версии'**
  String get formVersions;

  /// No description provided for @formVersionN.
  ///
  /// In ru, this message translates to:
  /// **'Версия {n}'**
  String formVersionN(int n);

  /// No description provided for @formQuestionsN.
  ///
  /// In ru, this message translates to:
  /// **'Вопросов: {n}'**
  String formQuestionsN(int n);

  /// No description provided for @formEditHint.
  ///
  /// In ru, this message translates to:
  /// **'Изменения попадают в черновик новой версии; утверждённая версия не меняется.'**
  String get formEditHint;

  /// No description provided for @formExtras.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительные вопросы поставщикам'**
  String get formExtras;

  /// No description provided for @formExtrasHint.
  ///
  /// In ru, this message translates to:
  /// **'Задаются только одному поставщику и в общее сравнение не входят.'**
  String get formExtrasHint;

  /// No description provided for @formExtraAdd.
  ///
  /// In ru, this message translates to:
  /// **'Доп. вопрос'**
  String get formExtraAdd;

  /// No description provided for @formPickTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выберите вопросы'**
  String get formPickTitle;

  /// No description provided for @formPickAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить ({n})'**
  String formPickAdd(int n);

  /// No description provided for @formInForm.
  ///
  /// In ru, this message translates to:
  /// **'Уже добавлен'**
  String get formInForm;

  /// No description provided for @formLibraryEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Библиотека вопросов пуста. Создайте вопрос.'**
  String get formLibraryEmpty;

  /// No description provided for @formLocked.
  ///
  /// In ru, this message translates to:
  /// **'Опросный лист нельзя изменить: проект закрыт или линия в архиве'**
  String get formLocked;

  /// No description provided for @qaUnit.
  ///
  /// In ru, this message translates to:
  /// **'Единица измерения'**
  String get qaUnit;

  /// No description provided for @formWord.
  ///
  /// In ru, this message translates to:
  /// **'Word'**
  String get formWord;

  /// No description provided for @formWordDraftQ.
  ///
  /// In ru, this message translates to:
  /// **'Черновик ещё не утверждён. С какой версией подготовить Word?'**
  String get formWordDraftQ;

  /// No description provided for @formWordPublishAndMake.
  ///
  /// In ru, this message translates to:
  /// **'Утвердить и подготовить'**
  String get formWordPublishAndMake;

  /// No description provided for @formWordUseCurrent.
  ///
  /// In ru, this message translates to:
  /// **'С версией {n}'**
  String formWordUseCurrent(int n);

  /// No description provided for @formWordReady.
  ///
  /// In ru, this message translates to:
  /// **'Word готов и добавлен в Библиотеку: {name}'**
  String formWordReady(String name);

  /// No description provided for @formWordSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить на телефон'**
  String get formWordSave;

  /// No description provided for @formWordSaved.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено'**
  String get formWordSaved;

  /// No description provided for @formWordOpen.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get formWordOpen;

  /// No description provided for @formWordIssued.
  ///
  /// In ru, this message translates to:
  /// **'Word: версия {n}, {d}'**
  String formWordIssued(int n, String d);

  /// No description provided for @formWordNoVersion.
  ///
  /// In ru, this message translates to:
  /// **'Сначала утвердите версию опросного листа'**
  String get formWordNoVersion;

  /// No description provided for @wordTitle.
  ///
  /// In ru, this message translates to:
  /// **'Технический опросный лист'**
  String get wordTitle;

  /// No description provided for @wordDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get wordDate;

  /// No description provided for @wordIntro.
  ///
  /// In ru, this message translates to:
  /// **'Пожалуйста, впишите ответы в рамки под вопросами. Не меняйте номера и коды вопросов ([Q-…]).'**
  String get wordIntro;

  /// No description provided for @wordPlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Впишите ответ здесь'**
  String get wordPlaceholder;

  /// No description provided for @wordYesNo.
  ///
  /// In ru, this message translates to:
  /// **'Да / Нет'**
  String get wordYesNo;

  /// No description provided for @wordChooseOne.
  ///
  /// In ru, this message translates to:
  /// **'Выберите один вариант'**
  String get wordChooseOne;

  /// No description provided for @wordChooseMany.
  ///
  /// In ru, this message translates to:
  /// **'Можно выбрать несколько'**
  String get wordChooseMany;

  /// No description provided for @wordDateHint.
  ///
  /// In ru, this message translates to:
  /// **'Дата (дд.мм.гггг)'**
  String get wordDateHint;

  /// No description provided for @wordNumberHint.
  ///
  /// In ru, this message translates to:
  /// **'Число'**
  String get wordNumberHint;

  /// No description provided for @wordNoGroup.
  ///
  /// In ru, this message translates to:
  /// **'Общие'**
  String get wordNoGroup;

  /// No description provided for @wordSupplier.
  ///
  /// In ru, this message translates to:
  /// **'Поставщик'**
  String get wordSupplier;

  /// No description provided for @wordVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия опросного листа'**
  String get wordVersion;

  /// No description provided for @formImport.
  ///
  /// In ru, this message translates to:
  /// **'Загрузить ответ'**
  String get formImport;

  /// No description provided for @formAnswered.
  ///
  /// In ru, this message translates to:
  /// **'Ответы (версия {v}): {n} из {total}'**
  String formAnswered(int v, int n, int total);

  /// No description provided for @impTitle.
  ///
  /// In ru, this message translates to:
  /// **'Проверка ответов'**
  String get impTitle;

  /// No description provided for @impMatched.
  ///
  /// In ru, this message translates to:
  /// **'Новые ответы'**
  String get impMatched;

  /// No description provided for @impOverwrite.
  ///
  /// In ru, this message translates to:
  /// **'Отличаются от прежних'**
  String get impOverwrite;

  /// No description provided for @impSame.
  ///
  /// In ru, this message translates to:
  /// **'Без изменений'**
  String get impSame;

  /// No description provided for @impAmbiguous.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось распознать'**
  String get impAmbiguous;

  /// No description provided for @impMissing.
  ///
  /// In ru, this message translates to:
  /// **'Без ответа в файле'**
  String get impMissing;

  /// No description provided for @impUnrecognized.
  ///
  /// In ru, this message translates to:
  /// **'Лишние поля (нет в листе)'**
  String get impUnrecognized;

  /// No description provided for @impOld.
  ///
  /// In ru, this message translates to:
  /// **'Прежний'**
  String get impOld;

  /// No description provided for @impNew.
  ///
  /// In ru, this message translates to:
  /// **'Новый'**
  String get impNew;

  /// No description provided for @impKeepAsNote.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить текст как заметку'**
  String get impKeepAsNote;

  /// No description provided for @impSave.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить и сохранить ({n})'**
  String impSave(int n);

  /// No description provided for @impSaved.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено ответов: {n}'**
  String impSaved(int n);

  /// No description provided for @impNoProps.
  ///
  /// In ru, this message translates to:
  /// **'В файле нет данных опросного листа: вопросы найдены по кодам [Q-…].'**
  String get impNoProps;

  /// No description provided for @impByRefs.
  ///
  /// In ru, this message translates to:
  /// **'Поля ответов не найдены: ответы прочитаны по кодам [Q-…]. Проверьте внимательно.'**
  String get impByRefs;

  /// No description provided for @impVersion.
  ///
  /// In ru, this message translates to:
  /// **'Ответ по версии {v}'**
  String impVersion(int v);

  /// No description provided for @impFile.
  ///
  /// In ru, this message translates to:
  /// **'Файл: {name}'**
  String impFile(String name);

  /// No description provided for @errNotDocx.
  ///
  /// In ru, this message translates to:
  /// **'Выберите файл Word (.docx)'**
  String get errNotDocx;

  /// No description provided for @errUnreadable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось прочитать файл или он повреждён'**
  String get errUnreadable;

  /// No description provided for @errOtherSupplier.
  ///
  /// In ru, this message translates to:
  /// **'Это опросный лист другого поставщика ({name}). Ответы не загружены, чтобы не перепутать.'**
  String errOtherSupplier(String name);

  /// No description provided for @errOtherLine.
  ///
  /// In ru, this message translates to:
  /// **'Это опросный лист другой линии.'**
  String get errOtherLine;

  /// No description provided for @errUnknownVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия опросного листа из файла не найдена.'**
  String get errUnknownVersion;

  /// No description provided for @errNoQuestions.
  ///
  /// In ru, this message translates to:
  /// **'В файле не найдены вопросы опросного листа.'**
  String get errNoQuestions;

  /// No description provided for @errLocked.
  ///
  /// In ru, this message translates to:
  /// **'Проект закрыт или линия недоступна: ответы не принимаются.'**
  String get errLocked;

  /// No description provided for @supHasAnswers.
  ///
  /// In ru, this message translates to:
  /// **'У поставщика есть ответы в этой линии: убрать нельзя.'**
  String get supHasAnswers;

  /// No description provided for @lineHasAnswers.
  ///
  /// In ru, this message translates to:
  /// **'В линии есть ответы или предложения поставщиков: удалить нельзя, можно отправить в архив.'**
  String get lineHasAnswers;

  /// No description provided for @fmAnswers.
  ///
  /// In ru, this message translates to:
  /// **'Ответы'**
  String get fmAnswers;

  /// No description provided for @fmExtra.
  ///
  /// In ru, this message translates to:
  /// **'Дополнительный'**
  String get fmExtra;

  /// No description provided for @qtTitle.
  ///
  /// In ru, this message translates to:
  /// **'Предложения'**
  String get qtTitle;

  /// No description provided for @qtCount.
  ///
  /// In ru, this message translates to:
  /// **'Предложения: {n}'**
  String qtCount(int n);

  /// No description provided for @qtEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Предложений пока нет. Добавьте коммерческое предложение поставщика.'**
  String get qtEmpty;

  /// No description provided for @qtAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить предложение'**
  String get qtAdd;

  /// No description provided for @qtNew.
  ///
  /// In ru, this message translates to:
  /// **'Новое предложение'**
  String get qtNew;

  /// No description provided for @qtEdit.
  ///
  /// In ru, this message translates to:
  /// **'Предложение'**
  String get qtEdit;

  /// No description provided for @qtNumber.
  ///
  /// In ru, this message translates to:
  /// **'Номер предложения'**
  String get qtNumber;

  /// No description provided for @qtDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get qtDate;

  /// No description provided for @qtValid.
  ///
  /// In ru, this message translates to:
  /// **'Действует до'**
  String get qtValid;

  /// No description provided for @qtTotal.
  ///
  /// In ru, this message translates to:
  /// **'Итоговая цена'**
  String get qtTotal;

  /// No description provided for @qtCurrency.
  ///
  /// In ru, this message translates to:
  /// **'Валюта'**
  String get qtCurrency;

  /// No description provided for @qtItems.
  ///
  /// In ru, this message translates to:
  /// **'Состав цены'**
  String get qtItems;

  /// No description provided for @qtItemEquipment.
  ///
  /// In ru, this message translates to:
  /// **'Оборудование'**
  String get qtItemEquipment;

  /// No description provided for @qtItemTransport.
  ///
  /// In ru, this message translates to:
  /// **'Доставка'**
  String get qtItemTransport;

  /// No description provided for @qtItemInstallation.
  ///
  /// In ru, this message translates to:
  /// **'Монтаж'**
  String get qtItemInstallation;

  /// No description provided for @qtItemCommissioning.
  ///
  /// In ru, this message translates to:
  /// **'Пусконаладка'**
  String get qtItemCommissioning;

  /// No description provided for @qtItemTraining.
  ///
  /// In ru, this message translates to:
  /// **'Обучение'**
  String get qtItemTraining;

  /// No description provided for @qtItemTax.
  ///
  /// In ru, this message translates to:
  /// **'Налоги'**
  String get qtItemTax;

  /// No description provided for @qtItemOther.
  ///
  /// In ru, this message translates to:
  /// **'Прочее'**
  String get qtItemOther;

  /// No description provided for @qtSumOfItems.
  ///
  /// In ru, this message translates to:
  /// **'Сумма по составу: {sum}'**
  String qtSumOfItems(String sum);

  /// No description provided for @qtMixedCurrency.
  ///
  /// In ru, this message translates to:
  /// **'В составе разные валюты: укажите итоговую цену вручную.'**
  String get qtMixedCurrency;

  /// No description provided for @qtPayment.
  ///
  /// In ru, this message translates to:
  /// **'Условия оплаты'**
  String get qtPayment;

  /// No description provided for @qtDelivery.
  ///
  /// In ru, this message translates to:
  /// **'Срок поставки'**
  String get qtDelivery;

  /// No description provided for @qtWarranty.
  ///
  /// In ru, this message translates to:
  /// **'Гарантия'**
  String get qtWarranty;

  /// No description provided for @qtNotes.
  ///
  /// In ru, this message translates to:
  /// **'Примечания'**
  String get qtNotes;

  /// No description provided for @qtDocs.
  ///
  /// In ru, this message translates to:
  /// **'Документы'**
  String get qtDocs;

  /// No description provided for @qtDocAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить документ'**
  String get qtDocAdd;

  /// No description provided for @qtDeleteConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить это предложение? Документы останутся в библиотеке.'**
  String get qtDeleteConfirm;

  /// No description provided for @supHasQuotes.
  ///
  /// In ru, this message translates to:
  /// **'У поставщика есть предложения в этой линии: убрать нельзя.'**
  String get supHasQuotes;

  /// No description provided for @curTitle.
  ///
  /// In ru, this message translates to:
  /// **'Валюта и курсы'**
  String get curTitle;

  /// No description provided for @curMain.
  ///
  /// In ru, this message translates to:
  /// **'Валюта сравнения'**
  String get curMain;

  /// No description provided for @curHint.
  ///
  /// In ru, this message translates to:
  /// **'Цены предложений пересчитываются в эту валюту по вашим курсам. Без курса разные валюты не сравниваются.'**
  String get curHint;

  /// No description provided for @curRate.
  ///
  /// In ru, this message translates to:
  /// **'1 {cur} ='**
  String curRate(String cur);

  /// No description provided for @curOther.
  ///
  /// In ru, this message translates to:
  /// **'Другая валюта'**
  String get curOther;

  /// No description provided for @curAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get curAdd;

  /// No description provided for @curNone.
  ///
  /// In ru, this message translates to:
  /// **'Не задана'**
  String get curNone;

  /// No description provided for @curSummary.
  ///
  /// In ru, this message translates to:
  /// **'{cur} · курсов: {n}'**
  String curSummary(String cur, int n);

  /// No description provided for @cmpTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сравнение'**
  String get cmpTitle;

  /// No description provided for @cmpCardHint.
  ///
  /// In ru, this message translates to:
  /// **'Ответы и предложения поставщиков рядом'**
  String get cmpCardHint;

  /// No description provided for @cmpCommon.
  ///
  /// In ru, this message translates to:
  /// **'Общие вопросы'**
  String get cmpCommon;

  /// No description provided for @cmpPartial.
  ///
  /// In ru, this message translates to:
  /// **'Вопросы только для части поставщиков'**
  String get cmpPartial;

  /// No description provided for @cmpMixed.
  ///
  /// In ru, this message translates to:
  /// **'Поставщики ответили на разные версии опросного листа: вопросы не из всех версий показаны отдельно.'**
  String get cmpMixed;

  /// No description provided for @cmpMissing.
  ///
  /// In ru, this message translates to:
  /// **'Нет ответа'**
  String get cmpMissing;

  /// No description provided for @cmpNotAsked.
  ///
  /// In ru, this message translates to:
  /// **'Не спрашивали'**
  String get cmpNotAsked;

  /// No description provided for @cmpCommercial.
  ///
  /// In ru, this message translates to:
  /// **'Коммерческое предложение'**
  String get cmpCommercial;

  /// No description provided for @cmpPriceIn.
  ///
  /// In ru, this message translates to:
  /// **'Цена в {cur}'**
  String cmpPriceIn(String cur);

  /// No description provided for @cmpNoRate.
  ///
  /// In ru, this message translates to:
  /// **'Нет курса'**
  String get cmpNoRate;

  /// No description provided for @cmpNoQuote.
  ///
  /// In ru, this message translates to:
  /// **'Нет предложения'**
  String get cmpNoQuote;

  /// No description provided for @cmpFilterAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get cmpFilterAll;

  /// No description provided for @cmpFilterDiff.
  ///
  /// In ru, this message translates to:
  /// **'С различиями'**
  String get cmpFilterDiff;

  /// No description provided for @cmpFilterMissing.
  ///
  /// In ru, this message translates to:
  /// **'С пропусками'**
  String get cmpFilterMissing;

  /// No description provided for @cmpUnitsDiffer.
  ///
  /// In ru, this message translates to:
  /// **'Разные единицы: числовое сравнение невозможно'**
  String get cmpUnitsDiffer;

  /// No description provided for @cmpNoSuppliers.
  ///
  /// In ru, this message translates to:
  /// **'Нет поставщиков для сравнения'**
  String get cmpNoSuppliers;

  /// No description provided for @cmpNoRows.
  ///
  /// In ru, this message translates to:
  /// **'Нет вопросов для показа'**
  String get cmpNoRows;

  /// No description provided for @cmpQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос'**
  String get cmpQuestion;

  /// No description provided for @evTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оценка'**
  String get evTitle;

  /// No description provided for @evScale.
  ///
  /// In ru, this message translates to:
  /// **'Шкала баллов'**
  String get evScale;

  /// No description provided for @evScaleLocked.
  ///
  /// In ru, this message translates to:
  /// **'После выставления баллов шкала не меняется.'**
  String get evScaleLocked;

  /// No description provided for @evCriteria.
  ///
  /// In ru, this message translates to:
  /// **'Критерии'**
  String get evCriteria;

  /// No description provided for @evAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить критерий'**
  String get evAdd;

  /// No description provided for @evCriterion.
  ///
  /// In ru, this message translates to:
  /// **'Критерий'**
  String get evCriterion;

  /// No description provided for @evName.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get evName;

  /// No description provided for @evWeight.
  ///
  /// In ru, this message translates to:
  /// **'Вес, %'**
  String get evWeight;

  /// No description provided for @evDirHigher.
  ///
  /// In ru, this message translates to:
  /// **'Чем больше, тем лучше'**
  String get evDirHigher;

  /// No description provided for @evDirLower.
  ///
  /// In ru, this message translates to:
  /// **'Чем меньше, тем лучше'**
  String get evDirLower;

  /// No description provided for @evLink.
  ///
  /// In ru, this message translates to:
  /// **'Связь с данными'**
  String get evLink;

  /// No description provided for @evLinkNone.
  ///
  /// In ru, this message translates to:
  /// **'Только вручную'**
  String get evLinkNone;

  /// No description provided for @evLinkPrice.
  ///
  /// In ru, this message translates to:
  /// **'Цена предложения'**
  String get evLinkPrice;

  /// No description provided for @evLinkQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Числовой вопрос'**
  String get evLinkQuestion;

  /// No description provided for @evNoNumberQuestions.
  ///
  /// In ru, this message translates to:
  /// **'В опросном листе нет числовых вопросов'**
  String get evNoNumberQuestions;

  /// No description provided for @evWeightSum.
  ///
  /// In ru, this message translates to:
  /// **'Сумма весов: {sum}%'**
  String evWeightSum(String sum);

  /// No description provided for @evWeightBad.
  ///
  /// In ru, this message translates to:
  /// **'Сумма весов должна быть 100%.'**
  String get evWeightBad;

  /// No description provided for @evIncomplete.
  ///
  /// In ru, this message translates to:
  /// **'Оценка не завершена'**
  String get evIncomplete;

  /// No description provided for @evMissingN.
  ///
  /// In ru, this message translates to:
  /// **'нет баллов: {n}'**
  String evMissingN(int n);

  /// No description provided for @evResult.
  ///
  /// In ru, this message translates to:
  /// **'Итог'**
  String get evResult;

  /// No description provided for @evNoCriteria.
  ///
  /// In ru, this message translates to:
  /// **'Критериев нет. Добавьте критерии и их веса сами.'**
  String get evNoCriteria;

  /// No description provided for @evSuggest.
  ///
  /// In ru, this message translates to:
  /// **'Предложить баллы'**
  String get evSuggest;

  /// No description provided for @evSuggested.
  ///
  /// In ru, this message translates to:
  /// **'Выставлено баллов: {n}. Проверьте их.'**
  String evSuggested(int n);

  /// No description provided for @evNothingToSuggest.
  ///
  /// In ru, this message translates to:
  /// **'Нет сопоставимых данных для подсказки'**
  String get evNothingToSuggest;

  /// No description provided for @evScoreNote.
  ///
  /// In ru, this message translates to:
  /// **'Пояснение'**
  String get evScoreNote;

  /// No description provided for @evDeleteConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить критерий и его баллы?'**
  String get evDeleteConfirm;

  /// No description provided for @evHint.
  ///
  /// In ru, this message translates to:
  /// **'Итог — только подсказка: решение принимаете вы.'**
  String get evHint;

  /// No description provided for @evBadWeight.
  ///
  /// In ru, this message translates to:
  /// **'Вес от 0 до 100'**
  String get evBadWeight;

  /// No description provided for @decTitle.
  ///
  /// In ru, this message translates to:
  /// **'Решение'**
  String get decTitle;

  /// No description provided for @decNone.
  ///
  /// In ru, this message translates to:
  /// **'Победитель не выбран'**
  String get decNone;

  /// No description provided for @decWinner.
  ///
  /// In ru, this message translates to:
  /// **'Выбран: {name}'**
  String decWinner(String name);

  /// No description provided for @decWinnerBadge.
  ///
  /// In ru, this message translates to:
  /// **'Победитель'**
  String get decWinnerBadge;

  /// No description provided for @decPickHint.
  ///
  /// In ru, this message translates to:
  /// **'Для линии выбирается только один поставщик. Остальные поставщики и их предложения остаются в проекте.'**
  String get decPickHint;

  /// No description provided for @decStrengths.
  ///
  /// In ru, this message translates to:
  /// **'Сильные стороны'**
  String get decStrengths;

  /// No description provided for @decWeaknesses.
  ///
  /// In ru, this message translates to:
  /// **'Слабые стороны'**
  String get decWeaknesses;

  /// No description provided for @decNotes.
  ///
  /// In ru, this message translates to:
  /// **'Обоснование решения'**
  String get decNotes;

  /// No description provided for @decReview.
  ///
  /// In ru, this message translates to:
  /// **'Проверить и подтвердить'**
  String get decReview;

  /// No description provided for @decConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердите решение'**
  String get decConfirmTitle;

  /// No description provided for @decConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждаю'**
  String get decConfirm;

  /// No description provided for @decScore.
  ///
  /// In ru, this message translates to:
  /// **'Оценка: {v}'**
  String decScore(String v);

  /// No description provided for @decScoreIncomplete.
  ///
  /// In ru, this message translates to:
  /// **'Оценка: не завершена'**
  String get decScoreIncomplete;

  /// No description provided for @decPrice.
  ///
  /// In ru, this message translates to:
  /// **'Цена: {v}'**
  String decPrice(String v);

  /// No description provided for @decOthers.
  ///
  /// In ru, this message translates to:
  /// **'Другие поставщики'**
  String get decOthers;

  /// No description provided for @decDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата решения: {date}'**
  String decDate(String date);

  /// No description provided for @decReopen.
  ///
  /// In ru, this message translates to:
  /// **'Пересмотреть решение'**
  String get decReopen;

  /// No description provided for @decReopenQ.
  ///
  /// In ru, this message translates to:
  /// **'При пересмотре текущее решение сохранится в истории. Укажите причину.'**
  String get decReopenQ;

  /// No description provided for @decReopenReason.
  ///
  /// In ru, this message translates to:
  /// **'Причина'**
  String get decReopenReason;

  /// No description provided for @decReopened.
  ///
  /// In ru, this message translates to:
  /// **'Пересмотрено {date}: {reason}'**
  String decReopened(String date, String reason);

  /// No description provided for @decHistory.
  ///
  /// In ru, this message translates to:
  /// **'История решений'**
  String get decHistory;

  /// No description provided for @decEvalWarn.
  ///
  /// In ru, this message translates to:
  /// **'Оценка не завершена: решение основано только на вашем суждении.'**
  String get decEvalWarn;

  /// No description provided for @supInDecision.
  ///
  /// In ru, this message translates to:
  /// **'По линии принято решение: поставщиков убрать нельзя.'**
  String get supInDecision;

  /// No description provided for @lineHasDecision.
  ///
  /// In ru, this message translates to:
  /// **'По линии есть решение: удалить нельзя, можно отправить в архив.'**
  String get lineHasDecision;

  /// No description provided for @qtInDecision.
  ///
  /// In ru, this message translates to:
  /// **'По линии есть решение: предложение удалить нельзя.'**
  String get qtInDecision;

  /// No description provided for @mediaTitle.
  ///
  /// In ru, this message translates to:
  /// **'Фото и видео'**
  String get mediaTitle;

  /// No description provided for @mediaEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Фото и видео пока нет'**
  String get mediaEmpty;

  /// No description provided for @videoRecord.
  ///
  /// In ru, this message translates to:
  /// **'Снять видео'**
  String get videoRecord;

  /// No description provided for @videoGallery.
  ///
  /// In ru, this message translates to:
  /// **'Видео из галереи'**
  String get videoGallery;

  /// No description provided for @mediaCaption.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get mediaCaption;

  /// No description provided for @mediaDeleteConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Удалить это вложение?'**
  String get mediaDeleteConfirm;

  /// No description provided for @videoError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть видео'**
  String get videoError;

  /// No description provided for @storageVideos.
  ///
  /// In ru, this message translates to:
  /// **'Видео'**
  String get storageVideos;

  /// No description provided for @storageVideoUsed.
  ///
  /// In ru, this message translates to:
  /// **'{n} · {size}'**
  String storageVideoUsed(int n, String size);

  /// No description provided for @storageUnused.
  ///
  /// In ru, this message translates to:
  /// **'Не используются: {n} · {size}'**
  String storageUnused(int n, String size);

  /// No description provided for @storageClean.
  ///
  /// In ru, this message translates to:
  /// **'Удалить неиспользуемые видео'**
  String get storageClean;

  /// No description provided for @storageCleanConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Будут удалены видео, которые нигде не используются: {n}. Продолжить?'**
  String storageCleanConfirm(int n);

  /// No description provided for @storageCleaned.
  ///
  /// In ru, this message translates to:
  /// **'Удалено видео: {n}'**
  String storageCleaned(int n);

  /// No description provided for @storageCleanRefused.
  ///
  /// In ru, this message translates to:
  /// **'Часть данных не прочитана: ради безопасности видео не удалены.'**
  String get storageCleanRefused;

  /// No description provided for @rpReports.
  ///
  /// In ru, this message translates to:
  /// **'Отчёты'**
  String get rpReports;

  /// No description provided for @rpAnswersTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ответы поставщика'**
  String get rpAnswersTitle;

  /// No description provided for @rpDecisionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Решение о закупке'**
  String get rpDecisionTitle;

  /// No description provided for @rpComparisonTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сравнение поставщиков'**
  String get rpComparisonTitle;

  /// No description provided for @rpOverview.
  ///
  /// In ru, this message translates to:
  /// **'Общий обзор'**
  String get rpOverview;

  /// No description provided for @rpAnswer.
  ///
  /// In ru, this message translates to:
  /// **'Ответ'**
  String get rpAnswer;

  /// No description provided for @rpAttachments.
  ///
  /// In ru, this message translates to:
  /// **'Вложения'**
  String get rpAttachments;

  /// No description provided for @rpPhotos.
  ///
  /// In ru, this message translates to:
  /// **'Фото: {n}'**
  String rpPhotos(int n);

  /// No description provided for @rpVideos.
  ///
  /// In ru, this message translates to:
  /// **'Видео: {n}'**
  String rpVideos(int n);

  /// No description provided for @rpCandidates.
  ///
  /// In ru, this message translates to:
  /// **'Поставщики-кандидаты'**
  String get rpCandidates;

  /// No description provided for @rpTechnical.
  ///
  /// In ru, this message translates to:
  /// **'Техническое сравнение'**
  String get rpTechnical;

  /// No description provided for @rpPrices.
  ///
  /// In ru, this message translates to:
  /// **'Сравнение цен'**
  String get rpPrices;

  /// No description provided for @rpCapacity.
  ///
  /// In ru, this message translates to:
  /// **'Мощность и числовые показатели'**
  String get rpCapacity;

  /// No description provided for @rpDeliveryWarranty.
  ///
  /// In ru, this message translates to:
  /// **'Поставка и гарантия'**
  String get rpDeliveryWarranty;

  /// No description provided for @rpMethodology.
  ///
  /// In ru, this message translates to:
  /// **'Методика оценки'**
  String get rpMethodology;

  /// No description provided for @rpRanking.
  ///
  /// In ru, this message translates to:
  /// **'Рейтинг поставщиков'**
  String get rpRanking;

  /// No description provided for @rpSelected.
  ///
  /// In ru, this message translates to:
  /// **'Выбранные поставщики'**
  String get rpSelected;

  /// No description provided for @rpFinal.
  ///
  /// In ru, this message translates to:
  /// **'Итоговое решение и рекомендации'**
  String get rpFinal;

  /// No description provided for @rpTotalScore.
  ///
  /// In ru, this message translates to:
  /// **'Итоговый балл'**
  String get rpTotalScore;

  /// No description provided for @rpRank.
  ///
  /// In ru, this message translates to:
  /// **'Место'**
  String get rpRank;

  /// No description provided for @rpMissingInfo.
  ///
  /// In ru, this message translates to:
  /// **'Нет ответа на вопросы'**
  String get rpMissingInfo;

  /// No description provided for @rpOffer.
  ///
  /// In ru, this message translates to:
  /// **'Предложение'**
  String get rpOffer;

  /// No description provided for @rpDirection.
  ///
  /// In ru, this message translates to:
  /// **'Направление'**
  String get rpDirection;

  /// No description provided for @rpNoData.
  ///
  /// In ru, this message translates to:
  /// **'Нет данных'**
  String get rpNoData;

  /// No description provided for @rpDecidedLines.
  ///
  /// In ru, this message translates to:
  /// **'Линии с решением: {done} из {total}'**
  String rpDecidedLines(int done, int total);

  /// No description provided for @rpSuppliersN.
  ///
  /// In ru, this message translates to:
  /// **'Поставщиков: {n}'**
  String rpSuppliersN(int n);

  /// No description provided for @rpLocation.
  ///
  /// In ru, this message translates to:
  /// **'Местоположение'**
  String get rpLocation;

  /// No description provided for @rpScaleN.
  ///
  /// In ru, this message translates to:
  /// **'Шкала баллов: 1–{n}'**
  String rpScaleN(int n);

  /// No description provided for @rpWordTemplate.
  ///
  /// In ru, this message translates to:
  /// **'Шаблон опросного листа (Word)'**
  String get rpWordTemplate;

  /// No description provided for @rpWordDecision.
  ///
  /// In ru, this message translates to:
  /// **'Документ решения (Word)'**
  String get rpWordDecision;

  /// No description provided for @rpWordAnswers.
  ///
  /// In ru, this message translates to:
  /// **'Отчёт по ответам (Word)'**
  String get rpWordAnswers;

  /// No description provided for @rpWordQuote.
  ///
  /// In ru, this message translates to:
  /// **'Отчёт по предложению (Word)'**
  String get rpWordQuote;

  /// No description provided for @rpExcel.
  ///
  /// In ru, this message translates to:
  /// **'Сравнительная таблица (Excel)'**
  String get rpExcel;

  /// No description provided for @rpPptx.
  ///
  /// In ru, this message translates to:
  /// **'Презентация (PowerPoint)'**
  String get rpPptx;

  /// No description provided for @rpReady.
  ///
  /// In ru, this message translates to:
  /// **'Файл готов и добавлен в Библиотеку: {name}'**
  String rpReady(String name);

  /// No description provided for @trTitle.
  ///
  /// In ru, this message translates to:
  /// **'Полный перенос'**
  String get trTitle;

  /// No description provided for @trCardHint.
  ///
  /// In ru, this message translates to:
  /// **'Все данные на другой телефон по QR-коду'**
  String get trCardHint;

  /// No description provided for @trOneWay.
  ///
  /// In ru, this message translates to:
  /// **'Это односторонняя замена: все данные принимающего телефона заменяются данными отправляющего. Это не синхронизация — дальнейшие изменения сами на другой телефон не попадут, нужен новый полный перенос.'**
  String get trOneWay;

  /// No description provided for @trNetworkHint.
  ///
  /// In ru, this message translates to:
  /// **'Оба телефона должны быть в одной сети Wi-Fi или подключены к точке доступа одного из них. Во время переноса держите экраны включёнными.'**
  String get trNetworkHint;

  /// No description provided for @trSend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить все данные'**
  String get trSend;

  /// No description provided for @trReceive.
  ///
  /// In ru, this message translates to:
  /// **'Принять данные'**
  String get trReceive;

  /// No description provided for @trScan.
  ///
  /// In ru, this message translates to:
  /// **'Отсканируйте QR-код отправляющего телефона'**
  String get trScan;

  /// No description provided for @trShowQr.
  ///
  /// In ru, this message translates to:
  /// **'На другом телефоне нажмите «Принять данные» и отсканируйте этот QR-код'**
  String get trShowQr;

  /// No description provided for @trPreparing.
  ///
  /// In ru, this message translates to:
  /// **'Подготовка данных…'**
  String get trPreparing;

  /// No description provided for @trWaiting.
  ///
  /// In ru, this message translates to:
  /// **'Ожидание другого телефона'**
  String get trWaiting;

  /// No description provided for @trConnecting.
  ///
  /// In ru, this message translates to:
  /// **'Подключение…'**
  String get trConnecting;

  /// No description provided for @trSending.
  ///
  /// In ru, this message translates to:
  /// **'Отправка'**
  String get trSending;

  /// No description provided for @trReceiving.
  ///
  /// In ru, this message translates to:
  /// **'Получение'**
  String get trReceiving;

  /// No description provided for @trImporting.
  ///
  /// In ru, this message translates to:
  /// **'Проверка полученных данных'**
  String get trImporting;

  /// No description provided for @trReplacing.
  ///
  /// In ru, this message translates to:
  /// **'Замена данных'**
  String get trReplacing;

  /// No description provided for @trVerifying.
  ///
  /// In ru, this message translates to:
  /// **'Проверка'**
  String get trVerifying;

  /// No description provided for @trCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Перенос завершён'**
  String get trCompleted;

  /// No description provided for @trCompletedReceiver.
  ///
  /// In ru, this message translates to:
  /// **'Теперь на этом телефоне данные отправляющего телефона.'**
  String get trCompletedReceiver;

  /// No description provided for @trCompletedSender.
  ///
  /// In ru, this message translates to:
  /// **'Другой телефон получил и проверил все данные.'**
  String get trCompletedSender;

  /// No description provided for @trExpired.
  ///
  /// In ru, this message translates to:
  /// **'Срок действия сеанса истёк. Начните заново.'**
  String get trExpired;

  /// No description provided for @trFailed.
  ///
  /// In ru, this message translates to:
  /// **'Перенос не удался'**
  String get trFailed;

  /// No description provided for @trDataSafe.
  ///
  /// In ru, this message translates to:
  /// **'Прежние данные этого телефона не изменены.'**
  String get trDataSafe;

  /// No description provided for @trProgress.
  ///
  /// In ru, this message translates to:
  /// **'{done} из {total} ({pct}%)'**
  String trProgress(String done, String total, int pct);

  /// No description provided for @trFilesN.
  ///
  /// In ru, this message translates to:
  /// **'Файлов: {n}'**
  String trFilesN(int n);

  /// No description provided for @trConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Заменить данные?'**
  String get trConfirmTitle;

  /// No description provided for @trConfirmWarn.
  ///
  /// In ru, this message translates to:
  /// **'Все данные этого телефона (места, документы, вопросы, закупки, фото, видео) будут удалены и заменены данными отправляющего телефона. Пока новые данные полностью не проверены, ничего не удаляется.'**
  String get trConfirmWarn;

  /// No description provided for @trNow.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас'**
  String get trNow;

  /// No description provided for @trNew.
  ///
  /// In ru, this message translates to:
  /// **'Новые'**
  String get trNew;

  /// No description provided for @trPlaces.
  ///
  /// In ru, this message translates to:
  /// **'Места'**
  String get trPlaces;

  /// No description provided for @trQuestions.
  ///
  /// In ru, this message translates to:
  /// **'Вопросы'**
  String get trQuestions;

  /// No description provided for @trVisits.
  ///
  /// In ru, this message translates to:
  /// **'Встречи'**
  String get trVisits;

  /// No description provided for @trProjects.
  ///
  /// In ru, this message translates to:
  /// **'Проекты закупок'**
  String get trProjects;

  /// No description provided for @trPhotos.
  ///
  /// In ru, this message translates to:
  /// **'Фото'**
  String get trPhotos;

  /// No description provided for @trVideos.
  ///
  /// In ru, this message translates to:
  /// **'Видео'**
  String get trVideos;

  /// No description provided for @trFiles.
  ///
  /// In ru, this message translates to:
  /// **'Все файлы'**
  String get trFiles;

  /// No description provided for @trSize.
  ///
  /// In ru, this message translates to:
  /// **'Объём'**
  String get trSize;

  /// No description provided for @trReplace.
  ///
  /// In ru, this message translates to:
  /// **'Заменить'**
  String get trReplace;

  /// No description provided for @trRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get trRetry;

  /// No description provided for @trDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get trDone;

  /// No description provided for @trSenderVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия на отправляющем телефоне: {v}'**
  String trSenderVersion(String v);

  /// No description provided for @trErrUnreachable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подключиться к отправляющему телефону. Проверьте, что оба телефона в одной сети.'**
  String get trErrUnreachable;

  /// No description provided for @trErrAuth.
  ///
  /// In ru, this message translates to:
  /// **'QR-код неверный или относится к другому сеансу.'**
  String get trErrAuth;

  /// No description provided for @trErrExpired.
  ///
  /// In ru, this message translates to:
  /// **'Срок действия этого QR-кода истёк. Начните заново на отправляющем телефоне.'**
  String get trErrExpired;

  /// No description provided for @trErrUpdateSender.
  ///
  /// In ru, this message translates to:
  /// **'На отправляющем телефоне старая версия приложения ({v}). Обновите её и повторите.'**
  String trErrUpdateSender(String v);

  /// No description provided for @trErrUpdateReceiver.
  ///
  /// In ru, this message translates to:
  /// **'На этом телефоне старая версия приложения. Обновите до версии {v} и повторите.'**
  String trErrUpdateReceiver(String v);

  /// No description provided for @trErrNoSpace.
  ///
  /// In ru, this message translates to:
  /// **'На этом телефоне недостаточно места.'**
  String get trErrNoSpace;

  /// No description provided for @trErrIntegrity.
  ///
  /// In ru, this message translates to:
  /// **'Файл пришёл повреждённым. Повторите.'**
  String get trErrIntegrity;

  /// No description provided for @trErrInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Это не QR-код переноса China Travel или данные неверны.'**
  String get trErrInvalid;

  /// No description provided for @trErrReplace.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось заменить данные; прежние данные восстановлены.'**
  String get trErrReplace;

  /// No description provided for @trErrCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Отменено'**
  String get trErrCancelled;

  /// No description provided for @trCameraError.
  ///
  /// In ru, this message translates to:
  /// **'Камера недоступна'**
  String get trCameraError;

  /// No description provided for @qiImport.
  ///
  /// In ru, this message translates to:
  /// **'Вопросы из документа'**
  String get qiImport;

  /// No description provided for @qiTitle.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте вопросы'**
  String get qiTitle;

  /// No description provided for @qiHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавятся только отмеченные вопросы. Название слайда станет меткой вопроса.'**
  String get qiHint;

  /// No description provided for @qiExists.
  ///
  /// In ru, this message translates to:
  /// **'Уже есть'**
  String get qiExists;

  /// No description provided for @qiAll.
  ///
  /// In ru, this message translates to:
  /// **'Отметить все'**
  String get qiAll;

  /// No description provided for @qiNone.
  ///
  /// In ru, this message translates to:
  /// **'Снять все'**
  String get qiNone;

  /// No description provided for @qiAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить вопросов: {n}'**
  String qiAdd(int n);

  /// No description provided for @qiAdded.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено вопросов: {n}'**
  String qiAdded(int n);

  /// No description provided for @qiNotPptx.
  ///
  /// In ru, this message translates to:
  /// **'Выберите файл PowerPoint (.pptx).'**
  String get qiNotPptx;

  /// No description provided for @qiUnreadable.
  ///
  /// In ru, this message translates to:
  /// **'Файл не читается или повреждён.'**
  String get qiUnreadable;

  /// No description provided for @qiNoQuestions.
  ///
  /// In ru, this message translates to:
  /// **'В файле нет таблицы со столбцом «Вопрос» или «Sorag».'**
  String get qiNoQuestions;

  /// No description provided for @warnBeyondEndDate.
  ///
  /// In ru, this message translates to:
  /// **'Маршрут не помещается в даты поездки'**
  String get warnBeyondEndDate;

  /// No description provided for @legFlight.
  ///
  /// In ru, this message translates to:
  /// **'Самолёт'**
  String get legFlight;

  /// No description provided for @tripDates.
  ///
  /// In ru, this message translates to:
  /// **'Даты поездки'**
  String get tripDates;

  /// No description provided for @tripDatesPick.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать даты'**
  String get tripDatesPick;

  /// No description provided for @tripDatesClear.
  ///
  /// In ru, this message translates to:
  /// **'Убрать даты'**
  String get tripDatesClear;

  /// No description provided for @tripStages.
  ///
  /// In ru, this message translates to:
  /// **'Порядок городов'**
  String get tripStages;

  /// No description provided for @tripStagesHint.
  ///
  /// In ru, this message translates to:
  /// **'Каждое место относится к ближайшему городу. Маршрут проходит города в этом порядке; между далёкими городами — самолёт.'**
  String get tripStagesHint;

  /// No description provided for @tripStageAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить город'**
  String get tripStageAdd;

  /// No description provided for @tripStageName.
  ///
  /// In ru, this message translates to:
  /// **'Название города'**
  String get tripStageName;

  /// No description provided for @tripStagePick.
  ///
  /// In ru, this message translates to:
  /// **'Город рядом с каким местом?'**
  String get tripStagePick;

  /// No description provided for @presetAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить план поездки по заводам'**
  String get presetAdd;

  /// No description provided for @presetAdded.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено мест: {n}'**
  String presetAdded(int n);

  /// No description provided for @docDownload.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить в файлы'**
  String get docDownload;

  /// No description provided for @docDownloadAll.
  ///
  /// In ru, this message translates to:
  /// **'Скачать всё (ZIP)'**
  String get docDownloadAll;

  /// No description provided for @docDownloadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить файл'**
  String get docDownloadFailed;

  /// No description provided for @catLocation.
  ///
  /// In ru, this message translates to:
  /// **'Место'**
  String get catLocation;

  /// No description provided for @critReject.
  ///
  /// In ru, this message translates to:
  /// **'✗ Не принимаем'**
  String get critReject;

  /// No description provided for @critAccept.
  ///
  /// In ru, this message translates to:
  /// **'✓ Принимаем'**
  String get critAccept;

  /// No description provided for @verdictCounts.
  ///
  /// In ru, this message translates to:
  /// **'✓ {a} · ✗ {r}'**
  String verdictCounts(int a, int r);

  /// No description provided for @freeVisitNew.
  ///
  /// In ru, this message translates to:
  /// **'Новый визит'**
  String get freeVisitNew;

  /// No description provided for @freeVisitTitle.
  ///
  /// In ru, this message translates to:
  /// **'Название (например, фирма)'**
  String get freeVisitTitle;

  /// No description provided for @freeVisitStart.
  ///
  /// In ru, this message translates to:
  /// **'Начать ({n})'**
  String freeVisitStart(int n);

  /// No description provided for @freeVisitPick.
  ///
  /// In ru, this message translates to:
  /// **'Выберите вопросы'**
  String get freeVisitPick;

  /// No description provided for @vsPrev.
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get vsPrev;

  /// No description provided for @vsNext.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get vsNext;

  /// No description provided for @vsPanel.
  ///
  /// In ru, this message translates to:
  /// **'Вопросы и итоги'**
  String get vsPanel;

  /// No description provided for @vsUnanswered.
  ///
  /// In ru, this message translates to:
  /// **'Без ответа ({n})'**
  String vsUnanswered(int n);

  /// No description provided for @vsAnswered.
  ///
  /// In ru, this message translates to:
  /// **'Отвеченные ({n})'**
  String vsAnswered(int n);

  /// No description provided for @vsNoneLeft.
  ///
  /// In ru, this message translates to:
  /// **'На все вопросы есть ответ'**
  String get vsNoneLeft;

  /// No description provided for @vsNoneAnswered.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет ответов'**
  String get vsNoneAnswered;

  /// No description provided for @pickExpandAll.
  ///
  /// In ru, this message translates to:
  /// **'Развернуть или свернуть все'**
  String get pickExpandAll;

  /// No description provided for @removeConfirmQ.
  ///
  /// In ru, this message translates to:
  /// **'Действительно удалить?'**
  String get removeConfirmQ;

  /// No description provided for @removeAction.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get removeAction;

  /// No description provided for @lvTitle.
  ///
  /// In ru, this message translates to:
  /// **'Встреча'**
  String get lvTitle;

  /// No description provided for @lvHint.
  ///
  /// In ru, this message translates to:
  /// **'Ответы по анкете на месте: ✗ / ✓, по одному вопросу'**
  String get lvHint;

  /// No description provided for @lvPickSupplier.
  ///
  /// In ru, this message translates to:
  /// **'С каким поставщиком встреча?'**
  String get lvPickSupplier;

  /// No description provided for @lvNoSuppliers.
  ///
  /// In ru, this message translates to:
  /// **'Сначала добавьте поставщика на линию'**
  String get lvNoSuppliers;

  /// No description provided for @lvNoForm.
  ///
  /// In ru, this message translates to:
  /// **'В анкете нет вопросов'**
  String get lvNoForm;

  /// No description provided for @lvDraftQ.
  ///
  /// In ru, this message translates to:
  /// **'Утверждённой версии анкеты нет. Ответы хранятся по версии: утвердить черновик и начать?'**
  String get lvDraftQ;

  /// No description provided for @lvDraftNewerQ.
  ///
  /// In ru, this message translates to:
  /// **'В анкете есть неутверждённые изменения.'**
  String get lvDraftNewerQ;

  /// No description provided for @lvPublishStart.
  ///
  /// In ru, this message translates to:
  /// **'Утвердить и начать'**
  String get lvPublishStart;

  /// No description provided for @lvUseCurrent.
  ///
  /// In ru, this message translates to:
  /// **'Начать с версии {n}'**
  String lvUseCurrent(int n);

  /// No description provided for @lvTransfer.
  ///
  /// In ru, this message translates to:
  /// **'Перенести в анкету'**
  String get lvTransfer;

  /// No description provided for @lvTransferQ.
  ///
  /// In ru, this message translates to:
  /// **'Перенести ответы в анкету {name}?'**
  String lvTransferQ(String name);

  /// No description provided for @lvBadge.
  ///
  /// In ru, this message translates to:
  /// **'Закупки · {line}'**
  String lvBadge(String line);

  /// No description provided for @lvLocked.
  ///
  /// In ru, this message translates to:
  /// **'Перенести ответы нельзя: проект завершён или в архиве, либо поставщик убран с линии'**
  String get lvLocked;

  /// No description provided for @trHintNetwork.
  ///
  /// In ru, this message translates to:
  /// **'Отключите VPN на обоих телефонах. Телефоны должны быть в одной сети Wi-Fi, или один подключён к точке доступа другого. Wi-Fi в отеле или офисе может изолировать устройства — тогда используйте точку доступа. Bluetooth не поддерживается.'**
  String get trHintNetwork;

  /// No description provided for @trTried.
  ///
  /// In ru, this message translates to:
  /// **'Проверенные адреса:'**
  String get trTried;

  /// No description provided for @impMissingVisit.
  ///
  /// In ru, this message translates to:
  /// **'Без ответа во встрече'**
  String get impMissingVisit;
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
