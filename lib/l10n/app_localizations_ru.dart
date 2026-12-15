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
  String get mapNormal => 'Карта';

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
  String get warnNoApiKey => 'Нет ключа маршрутов: время примерное';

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
  String get errInvalidKey => 'Ключ не подходит';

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

  @override
  String get documents => 'Документы';

  @override
  String get addFile => 'Добавить файл';

  @override
  String get files => 'Файлы';

  @override
  String get filesEmpty => 'Файлов нет';

  @override
  String get filterAll => 'Все';

  @override
  String deleteFileConfirm(String name) {
    return 'Удалить файл «$name»?';
  }

  @override
  String get fileOpenError => 'Не удалось открыть файл';

  @override
  String get filePassword => 'Файл защищён паролем';

  @override
  String get password => 'Пароль';

  @override
  String get wrongPassword => 'Неверный пароль';

  @override
  String get open => 'Открыть';

  @override
  String get search => 'Поиск';

  @override
  String get loading => 'Загрузка…';

  @override
  String get catHotel => 'Гостиница';

  @override
  String get showAddress => 'Показать адрес';

  @override
  String get copyAddress => 'Копировать адрес';

  @override
  String get copyCoords => 'Копировать координаты';

  @override
  String get copied => 'Скопировано';

  @override
  String get phone => 'Телефон';

  @override
  String get nameEn => 'Название (англ.)';

  @override
  String get nameZh => 'Название (кит.)';

  @override
  String get addressEn => 'Адрес (англ.)';

  @override
  String get addressZh => 'Адрес (кит.)';

  @override
  String get namesAndAddresses => 'Названия и адреса';

  @override
  String get tripStart => 'Начало поездки';

  @override
  String get departure => 'Вылет';

  @override
  String get ashgabatAirport => 'Международный аэропорт Ашхабада';

  @override
  String get arrivalQuestion => 'В какой аэропорт Китая вы прилетаете?';

  @override
  String get airportSearchHint => 'Название, город или код (CAN)';

  @override
  String get addByCoords => 'Добавить по координатам';

  @override
  String get airportName => 'Название аэропорта';

  @override
  String get firstQuestion => 'Куда поедете сначала?';

  @override
  String get firstFromList => 'Из списка';

  @override
  String get firstNewPlace => 'Новая гостиница или место';

  @override
  String get firstOnMap => 'Выбрать на карте';

  @override
  String get pickOnMapHint => 'Нажмите на карту и удерживайте';

  @override
  String get later => 'Позже';

  @override
  String get showOnMap => 'Показать на карте';

  @override
  String get reasonFirstDestination => 'Ваше первое место назначения';

  @override
  String get warnStartAirport =>
      'Местоположение неизвестно: начали с аэропорта';

  @override
  String get locationWhyTitle => 'Ваше местоположение';

  @override
  String get locationWhy =>
      'Местоположение нужно только чтобы строить маршрут от того места, где вы сейчас. Оно никуда не отправляется.';

  @override
  String get continueBtn => 'Продолжить';

  @override
  String get noPlacesYet => 'Пока нет мест';

  @override
  String get notChosen => 'Не выбрано';

  @override
  String get placeDetails => 'Подробнее';

  @override
  String get showWholeRoute => 'Весь маршрут';

  @override
  String get close => 'Закрыть';

  @override
  String get startChange => 'Изменить начало';

  @override
  String get startTitle => 'Откуда начать маршрут?';

  @override
  String get startFromGps => 'Местоположение телефона';

  @override
  String get chosenStart => 'Выбранная точка';

  @override
  String get searchGoogle => 'Искать в Google';

  @override
  String get addFromLibrary => 'Выбрать из библиотеки';

  @override
  String get unlinkFile => 'Отвязать от места';

  @override
  String get library => 'Библиотека';

  @override
  String get mapTab => 'Карта';

  @override
  String get addDocument => 'Добавить документ';

  @override
  String get librarySearchHint => 'Поиск документов';

  @override
  String get contentCategories => 'Категории';

  @override
  String get recentlyAdded => 'Недавно добавленные';

  @override
  String get recentlyOpened => 'Недавно открытые';

  @override
  String get favorites => 'Избранное';

  @override
  String get allDocuments => 'Все документы';

  @override
  String get gridView => 'Сеткой';

  @override
  String get listView => 'Списком';

  @override
  String get sortBy => 'Сортировка';

  @override
  String get sortName => 'По названию';

  @override
  String get sortAdded => 'По дате добавления';

  @override
  String get sortOpened => 'Недавно открытые';

  @override
  String get sortSize => 'По размеру';

  @override
  String get sortCategory => 'По категории';

  @override
  String get filterRecent => 'За 7 дней';

  @override
  String get libraryEmpty => 'Библиотека пуста. Начните с «Добавить документ»';

  @override
  String get catCompany => 'Профили компаний';

  @override
  String get catCatalog => 'Каталоги продукции';

  @override
  String get catPrices => 'Прайс-листы и предложения';

  @override
  String get catContracts => 'Договоры и соглашения';

  @override
  String get catTechnical => 'Техническая документация';

  @override
  String get catFinancial => 'Финансовые документы';

  @override
  String get catTravel => 'Документы для поездки';

  @override
  String get manageCategories => 'Управление категориями';

  @override
  String get newCategory => 'Новая категория';

  @override
  String get categoryName => 'Название категории';

  @override
  String get rename => 'Переименовать';

  @override
  String deleteCategoryConfirm(String name) {
    return 'Удалить категорию «$name»? Документы перейдут в «Другое».';
  }

  @override
  String get openDocument => 'Открыть документ';

  @override
  String get editInfo => 'Изменить информацию';

  @override
  String get addFavorite => 'В избранное';

  @override
  String get removeFavorite => 'Убрать из избранного';

  @override
  String get linkToPlace => 'Привязать к месту';

  @override
  String get deleteDocument => 'Удалить документ';

  @override
  String deleteDocConfirm(String name) {
    return 'Удалить «$name» из библиотеки навсегда? Все привязки к местам тоже будут удалены.';
  }

  @override
  String get fieldTitle => 'Название';

  @override
  String get fieldDescription => 'Описание';

  @override
  String get fieldTags => 'Теги (через запятую)';

  @override
  String get fieldCategory => 'Категория';

  @override
  String get fieldFormat => 'Формат';

  @override
  String get fieldSize => 'Размер';

  @override
  String get fieldAdded => 'Дата добавления';

  @override
  String get fieldFileName => 'Имя файла';

  @override
  String get linkedPlaces => 'Связанные места';

  @override
  String get noLinkedPlaces => 'Не привязан к местам';

  @override
  String get noPlacesToLink => 'Нет мест для привязки';

  @override
  String lastOpenedOn(String date) {
    return 'Открыт: $date';
  }

  @override
  String get tags => 'Теги';

  @override
  String continuePage(int n) {
    return 'Продолжить: стр. $n';
  }

  @override
  String continueSlide(int n) {
    return 'Продолжить: слайд $n';
  }

  @override
  String get storageTitle => 'Хранилище документов';

  @override
  String get storageCount => 'Документов';

  @override
  String get storageUsed => 'Занято';

  @override
  String storageMissing(int n) {
    return 'Файлы не найдены: $n';
  }

  @override
  String regionPlaces(int n) {
    return 'Сохранённых мест: $n';
  }

  @override
  String get regionNoPlaces => 'В этой провинции нет сохранённых мест';

  @override
  String get showPlaces => 'Показать места';

  @override
  String get hidePlaces => 'Скрыть места';

  @override
  String get myLocationBtn => 'Моё местоположение';

  @override
  String get wholeChina => 'Весь Китай';

  @override
  String get compassNorth => 'Повернуть на север';

  @override
  String get locationUnavailable => 'Не удалось определить местоположение';

  @override
  String get mapSearchHint => 'Провинция, город или место';

  @override
  String get hitPlace => 'Сохранённое место';

  @override
  String get hitProvince => 'Провинция';

  @override
  String get hitCity => 'Город';

  @override
  String sheetSummary(int remaining, int visited) {
    return 'Осталось $remaining · посещено $visited';
  }

  @override
  String routeTotal(String text) {
    return 'Маршрут: $text';
  }

  @override
  String get qaTab => 'Вопросы';

  @override
  String get qaSearchHint => 'Поиск вопросов';

  @override
  String get qaAdd => 'Добавить вопрос';

  @override
  String get qaEmpty =>
      'Вопросов пока нет. Нажмите «Добавить вопрос» и напишите свой.';

  @override
  String get qaNoGroup => 'Без группы';

  @override
  String get qaGroups => 'Группы';

  @override
  String get qaManageGroups => 'Управление группами';

  @override
  String get qaNewGroup => 'Новая группа';

  @override
  String get qaEditGroup => 'Изменить группу';

  @override
  String get qaGroupName => 'Название группы';

  @override
  String get qaGroupsEmpty => 'Групп пока нет';

  @override
  String get qaDescription => 'Описание';

  @override
  String qaDeleteGroupConfirm(String name) {
    return 'Удалить группу «$name»? Вопросы останутся без группы.';
  }

  @override
  String get qaNewQuestion => 'Новый вопрос';

  @override
  String get qaEditQuestion => 'Изменить вопрос';

  @override
  String get qaQuestionTitle => 'Вопрос';

  @override
  String get qaAnswerType => 'Тип ответа';

  @override
  String get typeYesNo => 'Да / Нет';

  @override
  String get typeShortText => 'Короткий текст';

  @override
  String get typeLongText => 'Длинный текст';

  @override
  String get typeNumber => 'Число';

  @override
  String get typeSingleChoice => 'Один вариант';

  @override
  String get typeMultiChoice => 'Несколько вариантов';

  @override
  String get typeDate => 'Дата';

  @override
  String get qaOptions => 'Варианты';

  @override
  String get qaAddOption => 'Добавить вариант';

  @override
  String qaOptionN(int n) {
    return 'Вариант $n';
  }

  @override
  String get qaGroup => 'Группа';

  @override
  String get qaTags => 'Теги';

  @override
  String get qaTagsHint => 'Через запятую: цена, образец';

  @override
  String get qaPriority => 'Приоритет';

  @override
  String get prioNone => 'Нет';

  @override
  String get prioLow => 'Низкий';

  @override
  String get prioMedium => 'Средний';

  @override
  String get prioHigh => 'Высокий';

  @override
  String get qaRequired => 'Обязательный';

  @override
  String get qaTitleRequired => 'Введите вопрос';

  @override
  String get qaOptionsMin => 'Нужно минимум 2 варианта';

  @override
  String get qaDuplicate => 'Дублировать';

  @override
  String get qaEdit => 'Изменить';

  @override
  String get qaDeleteQuestionConfirm =>
      'Удалить вопрос? Он будет убран со всех мест; ответы прошлых визитов сохранятся.';

  @override
  String qaUsedIn(int n) {
    return 'Мест: $n';
  }

  @override
  String get lqQuestions => 'Вопросы этого места';

  @override
  String get lqEmpty =>
      'К этому месту ещё не добавлены вопросы. Выберите из библиотеки или напишите новый.';

  @override
  String get lqPick => 'Выбрать из библиотеки';

  @override
  String lqPickAdd(int n) {
    return 'Добавить ($n)';
  }

  @override
  String get lqPickEmpty => 'В библиотеке нет вопросов для добавления';

  @override
  String get lqNewOnly => 'Вопрос только для этого места';

  @override
  String get lqEditOnly => 'Изменить только для этого места';

  @override
  String get lqRemove => 'Убрать с этого места';

  @override
  String get lqOnlyHere => 'Только здесь';

  @override
  String get lqStart => 'Начать визит';

  @override
  String get lqPlan => 'Запланировать';

  @override
  String get lqVisits => 'Визиты';

  @override
  String get lqNoVisits => 'Визитов пока нет';

  @override
  String get visitTitleLabel => 'Название (необязательно)';

  @override
  String get visitDateLabel => 'Дата';

  @override
  String get visitUntitled => 'Визит';

  @override
  String get visitDeleteConfirm =>
      'Удалить визит? Ответы и фото будут удалены; документы библиотеки останутся.';

  @override
  String get statusPlanned => 'Запланирован';

  @override
  String get statusInProgress => 'В процессе';

  @override
  String get statusCompleted => 'Завершён';

  @override
  String get statusCancelled => 'Отменён';

  @override
  String placeQaSummary(int q, int v) {
    return 'Вопросов: $q · визитов: $v';
  }

  @override
  String get visitBegin => 'Начать';

  @override
  String get visitComplete => 'Завершить визит';

  @override
  String visitCompleteConfirm(int n) {
    return 'Без ответа обязательных вопросов: $n. Всё равно завершить?';
  }

  @override
  String get visitCompleteAnyway => 'Завершить';

  @override
  String get visitNotes => 'Заметки по визиту';

  @override
  String get visitSaved => 'Сохранено';

  @override
  String visitRequiredLeft(int n) {
    return 'Осталось обязательных: $n';
  }

  @override
  String get visitNoQuestions => 'В этом визите нет вопросов';

  @override
  String get visitStatus => 'Статус';

  @override
  String get visitEdit => 'Изменить визит';

  @override
  String get answerYes => 'Да';

  @override
  String get answerNo => 'Нет';

  @override
  String get answerNa => 'Неприменимо';

  @override
  String get answerTextHint => 'Ответ';

  @override
  String get answerUnit => 'Единица';

  @override
  String get answerNumberInvalid => 'Введите число';

  @override
  String get answerPickDate => 'Выбрать дату';

  @override
  String get answerNote => 'Заметка';

  @override
  String get followUp => 'Требует уточнения';

  @override
  String get followUpDate => 'Срок';

  @override
  String get followUpNote => 'Что сделать';

  @override
  String get followUpDone => 'Выполнено';

  @override
  String get attachDoc => 'Прикрепить документ';

  @override
  String get attachNewDoc => 'Добавить новый документ';

  @override
  String get docMissing => 'Документ не найден';

  @override
  String get removeAttachment => 'Убрать';

  @override
  String get qaTabFollowUps => 'Ожидающие';

  @override
  String get qaVisitSearchHint => 'Поиск по ответам, заметкам, местам';

  @override
  String get qaNoFollowUps => 'Нет ожидающих задач';

  @override
  String sumAnswered(int n) {
    return 'Отвечено: $n';
  }

  @override
  String sumNa(int n) {
    return 'Неприменимо: $n';
  }

  @override
  String sumUnanswered(int n) {
    return 'Без ответа: $n';
  }

  @override
  String sumFollowUps(int n) {
    return 'Уточнить: $n';
  }

  @override
  String sumPhotos(int n) {
    return 'Фото: $n';
  }

  @override
  String sumDocs(int n) {
    return 'Документы: $n';
  }

  @override
  String get compareTitle => 'Сравнить';

  @override
  String get comparePick => 'С каким визитом сравнить?';

  @override
  String get compareNoOther => 'Других визитов в этом месте нет';

  @override
  String get compareChanged => 'Изменилось';

  @override
  String get visitLocked =>
      'Визит закрыт: чтобы изменить ответы, откройте его снова';

  @override
  String get visitReopen => 'Открыть снова';

  @override
  String get qaArchive => 'Архив';

  @override
  String get qaArchiveEmpty => 'В архиве нет вопросов';

  @override
  String get qaRestore => 'Восстановить';

  @override
  String get compareSamePlace => 'Это место';

  @override
  String get compareOtherPlaces => 'Другие места';

  @override
  String whatsNewTitle(String v) {
    return 'Обновлено до $v: что нового';
  }

  @override
  String get updateNow => 'Обновить';

  @override
  String get procTab => 'Закупки';

  @override
  String get procAddProject => 'Добавить проект';

  @override
  String get procNewProject => 'Новый проект';

  @override
  String get procEditProject => 'Изменить проект';

  @override
  String get procEmpty => 'Проектов пока нет. Нажмите «Добавить проект»';

  @override
  String get procArchivedEmpty => 'В архиве нет проектов';

  @override
  String get procActive => 'Активные';

  @override
  String get procName => 'Название проекта';

  @override
  String get procRef => 'Номер проекта';

  @override
  String get procDescription => 'Описание';

  @override
  String get procDeadline => 'Срок';

  @override
  String get procNoDeadline => 'Без срока';

  @override
  String procCreated(String d) {
    return 'Создан: $d';
  }

  @override
  String get procStatus => 'Статус';

  @override
  String get procArchive => 'В архив';

  @override
  String get procStatusDraft => 'Черновик';

  @override
  String get procStatusPreparation => 'Подготовка';

  @override
  String get procStatusEvaluation => 'Оценка поставщиков';

  @override
  String get procStatusComparison => 'Сравнение';

  @override
  String get procStatusDecisionPending => 'Ожидает решения';

  @override
  String get procStatusCompleted => 'Завершён';

  @override
  String get procStatusArchived => 'В архиве';

  @override
  String get procCompany => 'Компания';

  @override
  String get coName => 'Название компании';

  @override
  String get coEmail => 'Эл. почта';

  @override
  String get coLogo => 'Логотип';

  @override
  String get coLogoPick => 'Выбрать логотип';

  @override
  String get coLogoRemove => 'Удалить логотип';

  @override
  String get coHint =>
      'Эти данные используются в отчётах Word, Excel и PowerPoint';

  @override
  String get procLines => 'Линии';

  @override
  String get procAddLine => 'Добавить линию';

  @override
  String get procNewLine => 'Новая линия';

  @override
  String get procEditLine => 'Изменить линию';

  @override
  String get procLinesEmpty => 'Линий пока нет';

  @override
  String procArchivedLines(int n) {
    return 'Линии в архиве ($n)';
  }

  @override
  String get procLocked =>
      'Проект завершён или в архиве: состав поставщиков не меняется';

  @override
  String get lineName => 'Название линии';

  @override
  String get lineRequirements => 'Технические требования';

  @override
  String get lineCapacity => 'Целевая производительность';

  @override
  String get lineBudget => 'Бюджет';

  @override
  String get lineCurrency => 'Валюта';

  @override
  String get lineDelete => 'Удалить линию';

  @override
  String lineDeleteConfirm(String name, int n) {
    return 'Удалить линию «$name»? Поставщики будут убраны из линии ($n); их карточки останутся в списке поставщиков.';
  }

  @override
  String get lineArchivedNote => 'Эта линия в архиве';

  @override
  String get suppliers => 'Поставщики';

  @override
  String get supAdd => 'Добавить поставщика';

  @override
  String get supNew => 'Новый поставщик';

  @override
  String get supEdit => 'Изменить поставщика';

  @override
  String get supEmpty => 'Поставщиков пока нет';

  @override
  String get supArchivedEmpty => 'В архиве нет поставщиков';

  @override
  String get supSearchHint => 'Найти поставщика';

  @override
  String get supLineEmpty => 'В этой линии пока нет поставщиков';

  @override
  String get supNameZh => 'Название на китайском';

  @override
  String get supNameEn => 'Название на английском';

  @override
  String get supAddressZh => 'Адрес на китайском';

  @override
  String get supAddressEn => 'Адрес на английском';

  @override
  String get supCountry => 'Страна';

  @override
  String get supCity => 'Город';

  @override
  String get supContact => 'Контактное лицо';

  @override
  String get supPosition => 'Должность';

  @override
  String get supPlace => 'Место на карте';

  @override
  String get supNoPlace => 'Не привязано';

  @override
  String supInOtherLine(String line) {
    return 'Этот поставщик уже участвует в линии «$line» этого проекта. В одном проекте поставщик может быть только в одной линии.';
  }

  @override
  String supInLineShort(String line) {
    return 'Уже в линии: $line';
  }

  @override
  String supRemoveConfirm(String name) {
    return 'Убрать «$name» из этой линии? Карточка поставщика останется.';
  }

  @override
  String get supUsage => 'Участвует в линиях';

  @override
  String get supNotUsed => 'Не участвует ни в одной линии';

  @override
  String get supDelete => 'Удалить поставщика';

  @override
  String supDeleteConfirm(String name) {
    return 'Удалить поставщика «$name»?';
  }

  @override
  String get supInUse =>
      'Поставщик участвует в линиях, удалить нельзя. Можно отправить в архив.';

  @override
  String supCount(int n) {
    return 'Поставщиков: $n';
  }

  @override
  String get formTitle => 'Опросный лист';

  @override
  String get formEmpty => 'В опросном листе пока нет вопросов';

  @override
  String get formPublish => 'Утвердить версию';

  @override
  String formPublishConfirm(int n) {
    return 'После утверждения версия $n не меняется. Все поставщики этой линии получат эту версию. Продолжить?';
  }

  @override
  String formDraftBanner(int n) {
    return 'Версия $n — черновик (ещё не утверждена)';
  }

  @override
  String formCurrent(int n, String d) {
    return 'Действующая версия: $n ($d)';
  }

  @override
  String get formNoVersion => 'Утверждённой версии пока нет';

  @override
  String get formDiscard => 'Отменить черновик';

  @override
  String get formVersions => 'Версии';

  @override
  String formVersionN(int n) {
    return 'Версия $n';
  }

  @override
  String formQuestionsN(int n) {
    return 'Вопросов: $n';
  }

  @override
  String get formEditHint =>
      'Изменения попадают в черновик новой версии; утверждённая версия не меняется.';

  @override
  String get formExtras => 'Дополнительные вопросы поставщикам';

  @override
  String get formExtrasHint =>
      'Задаются только одному поставщику и в общее сравнение не входят.';

  @override
  String get formExtraAdd => 'Доп. вопрос';

  @override
  String get formPickTitle => 'Выберите вопросы';

  @override
  String formPickAdd(int n) {
    return 'Добавить ($n)';
  }

  @override
  String get formInForm => 'Уже добавлен';

  @override
  String get formLibraryEmpty => 'Библиотека вопросов пуста. Создайте вопрос.';

  @override
  String get formLocked =>
      'Опросный лист нельзя изменить: проект закрыт или линия в архиве';

  @override
  String get qaUnit => 'Единица измерения';

  @override
  String get formWord => 'Word';

  @override
  String get formWordDraftQ =>
      'Черновик ещё не утверждён. С какой версией подготовить Word?';

  @override
  String get formWordPublishAndMake => 'Утвердить и подготовить';

  @override
  String formWordUseCurrent(int n) {
    return 'С версией $n';
  }

  @override
  String formWordReady(String name) {
    return 'Word готов и добавлен в Библиотеку: $name';
  }

  @override
  String get formWordSave => 'Сохранить на телефон';

  @override
  String get formWordSaved => 'Сохранено';

  @override
  String get formWordOpen => 'Открыть';

  @override
  String formWordIssued(int n, String d) {
    return 'Word: версия $n, $d';
  }

  @override
  String get formWordNoVersion => 'Сначала утвердите версию опросного листа';

  @override
  String get wordTitle => 'Технический опросный лист';

  @override
  String get wordDate => 'Дата';

  @override
  String get wordIntro =>
      'Пожалуйста, впишите ответы в рамки под вопросами. Не меняйте номера и коды вопросов ([Q-…]).';

  @override
  String get wordPlaceholder => 'Впишите ответ здесь';

  @override
  String get wordYesNo => 'Да / Нет';

  @override
  String get wordChooseOne => 'Выберите один вариант';

  @override
  String get wordChooseMany => 'Можно выбрать несколько';

  @override
  String get wordDateHint => 'Дата (дд.мм.гггг)';

  @override
  String get wordNumberHint => 'Число';

  @override
  String get wordNoGroup => 'Общие';

  @override
  String get wordSupplier => 'Поставщик';

  @override
  String get wordVersion => 'Версия опросного листа';

  @override
  String get formImport => 'Загрузить ответ';

  @override
  String formAnswered(int v, int n, int total) {
    return 'Ответы (версия $v): $n из $total';
  }

  @override
  String get impTitle => 'Проверка ответов';

  @override
  String get impMatched => 'Новые ответы';

  @override
  String get impOverwrite => 'Отличаются от прежних';

  @override
  String get impSame => 'Без изменений';

  @override
  String get impAmbiguous => 'Не удалось распознать';

  @override
  String get impMissing => 'Без ответа в файле';

  @override
  String get impUnrecognized => 'Лишние поля (нет в листе)';

  @override
  String get impOld => 'Прежний';

  @override
  String get impNew => 'Новый';

  @override
  String get impKeepAsNote => 'Сохранить текст как заметку';

  @override
  String impSave(int n) {
    return 'Подтвердить и сохранить ($n)';
  }

  @override
  String impSaved(int n) {
    return 'Сохранено ответов: $n';
  }

  @override
  String get impNoProps =>
      'В файле нет данных опросного листа: вопросы найдены по кодам [Q-…].';

  @override
  String get impByRefs =>
      'Поля ответов не найдены: ответы прочитаны по кодам [Q-…]. Проверьте внимательно.';

  @override
  String impVersion(int v) {
    return 'Ответ по версии $v';
  }

  @override
  String impFile(String name) {
    return 'Файл: $name';
  }

  @override
  String get errNotDocx => 'Выберите файл Word (.docx)';

  @override
  String get errUnreadable => 'Не удалось прочитать файл или он повреждён';

  @override
  String errOtherSupplier(String name) {
    return 'Это опросный лист другого поставщика ($name). Ответы не загружены, чтобы не перепутать.';
  }

  @override
  String get errOtherLine => 'Это опросный лист другой линии.';

  @override
  String get errUnknownVersion => 'Версия опросного листа из файла не найдена.';

  @override
  String get errNoQuestions => 'В файле не найдены вопросы опросного листа.';

  @override
  String get errLocked =>
      'Проект закрыт или линия недоступна: ответы не принимаются.';

  @override
  String get supHasAnswers =>
      'У поставщика есть ответы в этой линии: убрать нельзя.';

  @override
  String get lineHasAnswers =>
      'В линии есть ответы или предложения поставщиков: удалить нельзя, можно отправить в архив.';

  @override
  String get fmAnswers => 'Ответы';

  @override
  String get fmExtra => 'Дополнительный';

  @override
  String get qtTitle => 'Предложения';

  @override
  String qtCount(int n) {
    return 'Предложения: $n';
  }

  @override
  String get qtEmpty =>
      'Предложений пока нет. Добавьте коммерческое предложение поставщика.';

  @override
  String get qtAdd => 'Добавить предложение';

  @override
  String get qtNew => 'Новое предложение';

  @override
  String get qtEdit => 'Предложение';

  @override
  String get qtNumber => 'Номер предложения';

  @override
  String get qtDate => 'Дата';

  @override
  String get qtValid => 'Действует до';

  @override
  String get qtTotal => 'Итоговая цена';

  @override
  String get qtCurrency => 'Валюта';

  @override
  String get qtItems => 'Состав цены';

  @override
  String get qtItemEquipment => 'Оборудование';

  @override
  String get qtItemTransport => 'Доставка';

  @override
  String get qtItemInstallation => 'Монтаж';

  @override
  String get qtItemCommissioning => 'Пусконаладка';

  @override
  String get qtItemTraining => 'Обучение';

  @override
  String get qtItemTax => 'Налоги';

  @override
  String get qtItemOther => 'Прочее';

  @override
  String qtSumOfItems(String sum) {
    return 'Сумма по составу: $sum';
  }

  @override
  String get qtMixedCurrency =>
      'В составе разные валюты: укажите итоговую цену вручную.';

  @override
  String get qtPayment => 'Условия оплаты';

  @override
  String get qtDelivery => 'Срок поставки';

  @override
  String get qtWarranty => 'Гарантия';

  @override
  String get qtNotes => 'Примечания';

  @override
  String get qtDocs => 'Документы';

  @override
  String get qtDocAdd => 'Добавить документ';

  @override
  String get qtDeleteConfirm =>
      'Удалить это предложение? Документы останутся в библиотеке.';

  @override
  String get supHasQuotes =>
      'У поставщика есть предложения в этой линии: убрать нельзя.';

  @override
  String get curTitle => 'Валюта и курсы';

  @override
  String get curMain => 'Валюта сравнения';

  @override
  String get curHint =>
      'Цены предложений пересчитываются в эту валюту по вашим курсам. Без курса разные валюты не сравниваются.';

  @override
  String curRate(String cur) {
    return '1 $cur =';
  }

  @override
  String get curOther => 'Другая валюта';

  @override
  String get curAdd => 'Добавить';

  @override
  String get curNone => 'Не задана';

  @override
  String curSummary(String cur, int n) {
    return '$cur · курсов: $n';
  }

  @override
  String get cmpTitle => 'Сравнение';

  @override
  String get cmpCardHint => 'Ответы и предложения поставщиков рядом';

  @override
  String get cmpCommon => 'Общие вопросы';

  @override
  String get cmpPartial => 'Вопросы только для части поставщиков';

  @override
  String get cmpMixed =>
      'Поставщики ответили на разные версии опросного листа: вопросы не из всех версий показаны отдельно.';

  @override
  String get cmpMissing => 'Нет ответа';

  @override
  String get cmpNotAsked => 'Не спрашивали';

  @override
  String get cmpCommercial => 'Коммерческое предложение';

  @override
  String cmpPriceIn(String cur) {
    return 'Цена в $cur';
  }

  @override
  String get cmpNoRate => 'Нет курса';

  @override
  String get cmpNoQuote => 'Нет предложения';

  @override
  String get cmpFilterAll => 'Все';

  @override
  String get cmpFilterDiff => 'С различиями';

  @override
  String get cmpFilterMissing => 'С пропусками';

  @override
  String get cmpUnitsDiffer => 'Разные единицы: числовое сравнение невозможно';

  @override
  String get cmpNoSuppliers => 'Нет поставщиков для сравнения';

  @override
  String get cmpNoRows => 'Нет вопросов для показа';

  @override
  String get cmpQuestion => 'Вопрос';

  @override
  String get evTitle => 'Оценка';

  @override
  String get evScale => 'Шкала баллов';

  @override
  String get evScaleLocked => 'После выставления баллов шкала не меняется.';

  @override
  String get evCriteria => 'Критерии';

  @override
  String get evAdd => 'Добавить критерий';

  @override
  String get evCriterion => 'Критерий';

  @override
  String get evName => 'Название';

  @override
  String get evWeight => 'Вес, %';

  @override
  String get evDirHigher => 'Чем больше, тем лучше';

  @override
  String get evDirLower => 'Чем меньше, тем лучше';

  @override
  String get evLink => 'Связь с данными';

  @override
  String get evLinkNone => 'Только вручную';

  @override
  String get evLinkPrice => 'Цена предложения';

  @override
  String get evLinkQuestion => 'Числовой вопрос';

  @override
  String get evNoNumberQuestions => 'В опросном листе нет числовых вопросов';

  @override
  String evWeightSum(String sum) {
    return 'Сумма весов: $sum%';
  }

  @override
  String get evWeightBad => 'Сумма весов должна быть 100%.';

  @override
  String get evIncomplete => 'Оценка не завершена';

  @override
  String evMissingN(int n) {
    return 'нет баллов: $n';
  }

  @override
  String get evResult => 'Итог';

  @override
  String get evNoCriteria => 'Критериев нет. Добавьте критерии и их веса сами.';

  @override
  String get evSuggest => 'Предложить баллы';

  @override
  String evSuggested(int n) {
    return 'Выставлено баллов: $n. Проверьте их.';
  }

  @override
  String get evNothingToSuggest => 'Нет сопоставимых данных для подсказки';

  @override
  String get evScoreNote => 'Пояснение';

  @override
  String get evDeleteConfirm => 'Удалить критерий и его баллы?';

  @override
  String get evHint => 'Итог — только подсказка: решение принимаете вы.';

  @override
  String get evBadWeight => 'Вес от 0 до 100';

  @override
  String get decTitle => 'Решение';

  @override
  String get decNone => 'Победитель не выбран';

  @override
  String decWinner(String name) {
    return 'Выбран: $name';
  }

  @override
  String get decWinnerBadge => 'Победитель';

  @override
  String get decPickHint =>
      'Для линии выбирается только один поставщик. Остальные поставщики и их предложения остаются в проекте.';

  @override
  String get decStrengths => 'Сильные стороны';

  @override
  String get decWeaknesses => 'Слабые стороны';

  @override
  String get decNotes => 'Обоснование решения';

  @override
  String get decReview => 'Проверить и подтвердить';

  @override
  String get decConfirmTitle => 'Подтвердите решение';

  @override
  String get decConfirm => 'Подтверждаю';

  @override
  String decScore(String v) {
    return 'Оценка: $v';
  }

  @override
  String get decScoreIncomplete => 'Оценка: не завершена';

  @override
  String decPrice(String v) {
    return 'Цена: $v';
  }

  @override
  String get decOthers => 'Другие поставщики';

  @override
  String decDate(String date) {
    return 'Дата решения: $date';
  }

  @override
  String get decReopen => 'Пересмотреть решение';

  @override
  String get decReopenQ =>
      'При пересмотре текущее решение сохранится в истории. Укажите причину.';

  @override
  String get decReopenReason => 'Причина';

  @override
  String decReopened(String date, String reason) {
    return 'Пересмотрено $date: $reason';
  }

  @override
  String get decHistory => 'История решений';

  @override
  String get decEvalWarn =>
      'Оценка не завершена: решение основано только на вашем суждении.';

  @override
  String get supInDecision =>
      'По линии принято решение: поставщиков убрать нельзя.';

  @override
  String get lineHasDecision =>
      'По линии есть решение: удалить нельзя, можно отправить в архив.';

  @override
  String get qtInDecision =>
      'По линии есть решение: предложение удалить нельзя.';

  @override
  String get mediaTitle => 'Фото и видео';

  @override
  String get mediaEmpty => 'Фото и видео пока нет';

  @override
  String get videoRecord => 'Снять видео';

  @override
  String get videoGallery => 'Видео из галереи';

  @override
  String get mediaCaption => 'Описание';

  @override
  String get mediaDeleteConfirm => 'Удалить это вложение?';

  @override
  String get videoError => 'Не удалось открыть видео';

  @override
  String get storageVideos => 'Видео';

  @override
  String storageVideoUsed(int n, String size) {
    return '$n · $size';
  }

  @override
  String storageUnused(int n, String size) {
    return 'Не используются: $n · $size';
  }

  @override
  String get storageClean => 'Удалить неиспользуемые видео';

  @override
  String storageCleanConfirm(int n) {
    return 'Будут удалены видео, которые нигде не используются: $n. Продолжить?';
  }

  @override
  String storageCleaned(int n) {
    return 'Удалено видео: $n';
  }

  @override
  String get storageCleanRefused =>
      'Часть данных не прочитана: ради безопасности видео не удалены.';

  @override
  String get rpReports => 'Отчёты';

  @override
  String get rpAnswersTitle => 'Ответы поставщика';

  @override
  String get rpDecisionTitle => 'Решение о закупке';

  @override
  String get rpComparisonTitle => 'Сравнение поставщиков';

  @override
  String get rpOverview => 'Общий обзор';

  @override
  String get rpAnswer => 'Ответ';

  @override
  String get rpAttachments => 'Вложения';

  @override
  String rpPhotos(int n) {
    return 'Фото: $n';
  }

  @override
  String rpVideos(int n) {
    return 'Видео: $n';
  }

  @override
  String get rpCandidates => 'Поставщики-кандидаты';

  @override
  String get rpTechnical => 'Техническое сравнение';

  @override
  String get rpPrices => 'Сравнение цен';

  @override
  String get rpCapacity => 'Мощность и числовые показатели';

  @override
  String get rpDeliveryWarranty => 'Поставка и гарантия';

  @override
  String get rpMethodology => 'Методика оценки';

  @override
  String get rpRanking => 'Рейтинг поставщиков';

  @override
  String get rpSelected => 'Выбранные поставщики';

  @override
  String get rpFinal => 'Итоговое решение и рекомендации';

  @override
  String get rpTotalScore => 'Итоговый балл';

  @override
  String get rpRank => 'Место';

  @override
  String get rpMissingInfo => 'Нет ответа на вопросы';

  @override
  String get rpOffer => 'Предложение';

  @override
  String get rpDirection => 'Направление';

  @override
  String get rpNoData => 'Нет данных';

  @override
  String rpDecidedLines(int done, int total) {
    return 'Линии с решением: $done из $total';
  }

  @override
  String rpSuppliersN(int n) {
    return 'Поставщиков: $n';
  }

  @override
  String get rpLocation => 'Местоположение';

  @override
  String rpScaleN(int n) {
    return 'Шкала баллов: 1–$n';
  }

  @override
  String get rpWordTemplate => 'Шаблон опросного листа (Word)';

  @override
  String get rpWordDecision => 'Документ решения (Word)';

  @override
  String get rpWordAnswers => 'Отчёт по ответам (Word)';

  @override
  String get rpWordQuote => 'Отчёт по предложению (Word)';

  @override
  String get rpExcel => 'Сравнительная таблица (Excel)';

  @override
  String get rpPptx => 'Презентация (PowerPoint)';

  @override
  String rpReady(String name) {
    return 'Файл готов и добавлен в Библиотеку: $name';
  }

  @override
  String get trTitle => 'Полный перенос';

  @override
  String get trCardHint => 'Все данные на другой телефон по QR-коду';

  @override
  String get trOneWay =>
      'Это односторонняя замена: все данные принимающего телефона заменяются данными отправляющего. Это не синхронизация — дальнейшие изменения сами на другой телефон не попадут, нужен новый полный перенос.';

  @override
  String get trNetworkHint =>
      'Оба телефона должны быть в одной сети Wi-Fi или подключены к точке доступа одного из них. Во время переноса держите экраны включёнными.';

  @override
  String get trSend => 'Отправить все данные';

  @override
  String get trReceive => 'Принять данные';

  @override
  String get trScan => 'Отсканируйте QR-код отправляющего телефона';

  @override
  String get trShowQr =>
      'На другом телефоне нажмите «Принять данные» и отсканируйте этот QR-код';

  @override
  String get trPreparing => 'Подготовка данных…';

  @override
  String get trWaiting => 'Ожидание другого телефона';

  @override
  String get trConnecting => 'Подключение…';

  @override
  String get trSending => 'Отправка';

  @override
  String get trReceiving => 'Получение';

  @override
  String get trImporting => 'Проверка полученных данных';

  @override
  String get trReplacing => 'Замена данных';

  @override
  String get trVerifying => 'Проверка';

  @override
  String get trCompleted => 'Перенос завершён';

  @override
  String get trCompletedReceiver =>
      'Теперь на этом телефоне данные отправляющего телефона.';

  @override
  String get trCompletedSender =>
      'Другой телефон получил и проверил все данные.';

  @override
  String get trExpired => 'Срок действия сеанса истёк. Начните заново.';

  @override
  String get trFailed => 'Перенос не удался';

  @override
  String get trDataSafe => 'Прежние данные этого телефона не изменены.';

  @override
  String trProgress(String done, String total, int pct) {
    return '$done из $total ($pct%)';
  }

  @override
  String trFilesN(int n) {
    return 'Файлов: $n';
  }

  @override
  String get trConfirmTitle => 'Заменить данные?';

  @override
  String get trConfirmWarn =>
      'Все данные этого телефона (места, документы, вопросы, закупки, фото, видео) будут удалены и заменены данными отправляющего телефона. Пока новые данные полностью не проверены, ничего не удаляется.';

  @override
  String get trNow => 'Сейчас';

  @override
  String get trNew => 'Новые';

  @override
  String get trPlaces => 'Места';

  @override
  String get trQuestions => 'Вопросы';

  @override
  String get trVisits => 'Встречи';

  @override
  String get trProjects => 'Проекты закупок';

  @override
  String get trPhotos => 'Фото';

  @override
  String get trVideos => 'Видео';

  @override
  String get trFiles => 'Все файлы';

  @override
  String get trSize => 'Объём';

  @override
  String get trReplace => 'Заменить';

  @override
  String get trRetry => 'Повторить';

  @override
  String get trDone => 'Готово';

  @override
  String trSenderVersion(String v) {
    return 'Версия на отправляющем телефоне: $v';
  }

  @override
  String get trErrUnreachable =>
      'Не удалось подключиться к отправляющему телефону. Проверьте, что оба телефона в одной сети.';

  @override
  String get trErrAuth => 'QR-код неверный или относится к другому сеансу.';

  @override
  String get trErrExpired =>
      'Срок действия этого QR-кода истёк. Начните заново на отправляющем телефоне.';

  @override
  String trErrUpdateSender(String v) {
    return 'На отправляющем телефоне старая версия приложения ($v). Обновите её и повторите.';
  }

  @override
  String trErrUpdateReceiver(String v) {
    return 'На этом телефоне старая версия приложения. Обновите до версии $v и повторите.';
  }

  @override
  String get trErrNoSpace => 'На этом телефоне недостаточно места.';

  @override
  String get trErrIntegrity => 'Файл пришёл повреждённым. Повторите.';

  @override
  String get trErrInvalid =>
      'Это не QR-код переноса China Travel или данные неверны.';

  @override
  String get trErrReplace =>
      'Не удалось заменить данные; прежние данные восстановлены.';

  @override
  String get trErrCancelled => 'Отменено';

  @override
  String get trCameraError => 'Камера недоступна';

  @override
  String get qiImport => 'Вопросы из документа';

  @override
  String get qiTitle => 'Проверьте вопросы';

  @override
  String get qiHint =>
      'Добавятся только отмеченные вопросы. Название слайда станет меткой вопроса.';

  @override
  String get qiExists => 'Уже есть';

  @override
  String get qiAll => 'Отметить все';

  @override
  String get qiNone => 'Снять все';

  @override
  String qiAdd(int n) {
    return 'Добавить вопросов: $n';
  }

  @override
  String qiAdded(int n) {
    return 'Добавлено вопросов: $n';
  }

  @override
  String get qiNotPptx => 'Выберите файл PowerPoint (.pptx).';

  @override
  String get qiUnreadable => 'Файл не читается или повреждён.';

  @override
  String get qiNoQuestions =>
      'В файле нет таблицы со столбцом «Вопрос» или «Sorag».';

  @override
  String get warnBeyondEndDate => 'Маршрут не помещается в даты поездки';

  @override
  String get legFlight => 'Самолёт';

  @override
  String get tripDates => 'Даты поездки';

  @override
  String get tripDatesPick => 'Выбрать даты';

  @override
  String get tripDatesClear => 'Убрать даты';

  @override
  String get tripStages => 'Порядок городов';

  @override
  String get tripStagesHint =>
      'Каждое место относится к ближайшему городу. Маршрут проходит города в этом порядке; между далёкими городами — самолёт.';

  @override
  String get tripStageAdd => 'Добавить город';

  @override
  String get tripStageName => 'Название города';

  @override
  String get tripStagePick => 'Город рядом с каким местом?';

  @override
  String get presetAdd => 'Добавить план поездки по заводам';

  @override
  String presetAdded(int n) {
    return 'Добавлено мест: $n';
  }

  @override
  String get docDownload => 'Сохранить в файлы';

  @override
  String get docDownloadAll => 'Скачать всё (ZIP)';

  @override
  String get docDownloadFailed => 'Не удалось сохранить файл';

  @override
  String get catLocation => 'Место';

  @override
  String get critReject => '✗ Не принимаем';

  @override
  String get critAccept => '✓ Принимаем';

  @override
  String verdictCounts(int a, int r) {
    return '✓ $a · ✗ $r';
  }

  @override
  String get freeVisitNew => 'Новый визит';

  @override
  String get freeVisitTitle => 'Название (например, фирма)';

  @override
  String freeVisitStart(int n) {
    return 'Начать ($n)';
  }

  @override
  String get freeVisitPick => 'Выберите вопросы';

  @override
  String get vsPrev => 'Назад';

  @override
  String get vsNext => 'Далее';

  @override
  String get vsPanel => 'Вопросы и итоги';

  @override
  String vsUnanswered(int n) {
    return 'Без ответа ($n)';
  }

  @override
  String vsAnswered(int n) {
    return 'Отвеченные ($n)';
  }

  @override
  String get vsNoneLeft => 'На все вопросы есть ответ';

  @override
  String get vsNoneAnswered => 'Пока нет ответов';

  @override
  String get pickExpandAll => 'Развернуть или свернуть все';

  @override
  String get removeConfirmQ => 'Действительно удалить?';

  @override
  String get removeAction => 'Удалить';

  @override
  String get lvTitle => 'Встреча';

  @override
  String get lvHint => 'Ответы по анкете на месте: ✗ / ✓, по одному вопросу';

  @override
  String get lvPickSupplier => 'С каким поставщиком встреча?';

  @override
  String get lvNoSuppliers => 'Сначала добавьте поставщика на линию';

  @override
  String get lvNoForm => 'В анкете нет вопросов';

  @override
  String get lvDraftQ =>
      'Утверждённой версии анкеты нет. Ответы хранятся по версии: утвердить черновик и начать?';

  @override
  String get lvDraftNewerQ => 'В анкете есть неутверждённые изменения.';

  @override
  String get lvPublishStart => 'Утвердить и начать';

  @override
  String lvUseCurrent(int n) {
    return 'Начать с версии $n';
  }

  @override
  String get lvTransfer => 'Перенести в анкету';

  @override
  String lvTransferQ(String name) {
    return 'Перенести ответы в анкету $name?';
  }

  @override
  String lvBadge(String line) {
    return 'Закупки · $line';
  }

  @override
  String get lvLocked =>
      'Перенести ответы нельзя: проект завершён или в архиве, либо поставщик убран с линии';

  @override
  String get trHintNetwork =>
      'Отключите VPN на обоих телефонах. Телефоны должны быть в одной сети Wi-Fi, или один подключён к точке доступа другого. Wi-Fi в отеле или офисе может изолировать устройства — тогда используйте точку доступа. Bluetooth не поддерживается.';

  @override
  String get trTried => 'Проверенные адреса:';

  @override
  String get impMissingVisit => 'Без ответа во встрече';
}
