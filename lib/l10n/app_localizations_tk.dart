// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkmen (`tk`).
class AppLocalizationsTk extends AppLocalizations {
  AppLocalizationsTk([String locale = 'tk']) : super(locale);

  @override
  String get appTitle => 'China Travel';

  @override
  String get noConnection =>
      'Baglanyşyk ýok. Karta birikmek üçin VPN arkaly birikiň';

  @override
  String get retry => 'Täzeden synanyş';

  @override
  String get noConnectionNav =>
      'Google bilen baglanyşyk ýok. Google Maps üçin VPN arkaly birikiň';

  @override
  String get openInGoogleMaps => 'Google Maps-da aç';

  @override
  String openInGoogleMapsPart(int n) {
    return 'Google Maps, $n-nji bölek';
  }

  @override
  String get mapNormal => 'Adaty';

  @override
  String get mapSatellite => 'Sputnik';

  @override
  String get addPlace => 'Ýer goş';

  @override
  String get planRoute => 'Rotany hasapla';

  @override
  String get planning => 'Rota hasaplanýar…';

  @override
  String get go => 'Git';

  @override
  String get cancel => 'Ýatyr';

  @override
  String get save => 'Ýatda sakla';

  @override
  String get delete => 'Poz';

  @override
  String get settings => 'Sazlamalar';

  @override
  String get language => 'Dil';

  @override
  String hoursN(int n) {
    return '$n sag';
  }

  @override
  String get searchHint => 'Ýer gözle';

  @override
  String get searchNeedsKey => 'Gözleg üçin Google açary gerek';

  @override
  String get notFound => 'Hiç zat tapylmady';

  @override
  String get linkHint => 'Google Maps salgysy ýa-da «giňlik, uzynlyk»';

  @override
  String get invalidLink => 'Salgydan ýer tapylmady';

  @override
  String get coordSystemQuestion => 'Bu koordinatlar nireden?';

  @override
  String get coordGcj => 'Google Maps (Hytaý)';

  @override
  String get coordWgs => 'GPS / surat (WGS-84)';

  @override
  String get nameLabel => 'Ady';

  @override
  String get newPlace => 'Täze ýer';

  @override
  String get category => 'Kategoriýa';

  @override
  String get catFactory => 'Fabrik';

  @override
  String get catBazaar => 'Bazar';

  @override
  String get catMarket => 'Market';

  @override
  String get catRestaurant => 'Restoran';

  @override
  String get catOffice => 'Ofis';

  @override
  String get catOther => 'Başga';

  @override
  String get visitDuration => 'Bolmaly wagt';

  @override
  String get note => 'Bellik';

  @override
  String get website => 'Saýt';

  @override
  String get websiteHint => 'Saýtyň salgysy (hökman däl)';

  @override
  String get openWebsite => 'Saýty aç';

  @override
  String deleted(String name) {
    return 'Pozuldy: $name';
  }

  @override
  String get undo => 'Yzyna al';

  @override
  String get deleteAll => 'Ähli ýerleri poz';

  @override
  String get deleteAllConfirm =>
      'Ähli ýerler pozulsynmy? Muny yzyna alyp bolmaýar.';

  @override
  String get address => 'Salgy';

  @override
  String get emptyList => 'Entek ýer ýok. «Ýer goş» bilen başlaň.';

  @override
  String get yourLocation => 'Siziň ýeriňiz';

  @override
  String get reasonNearestToYou => 'Size iň ýakyn';

  @override
  String get reasonFirstInList => 'Sanawda birinji';

  @override
  String reasonNearestNext(String prev) {
    return '«$prev» ýerinden iň ýakyn';
  }

  @override
  String reasonNext(String prev) {
    return '«$prev» ýerinden soň';
  }

  @override
  String get warnNoApiKey => 'Ugur açary ýok: wagtlar çak bilen';

  @override
  String get warnQuota => 'Google çägi doldy: wagtlar çak bilen';

  @override
  String get warnConnection => 'Google bilen baglanyşyk ýok: wagtlar çak bilen';

  @override
  String get warnApiError => 'Google ýalňyşlygy: käbir wagtlar çak bilen';

  @override
  String get warnNoLocation =>
      'Ýeriňiz tapylmady: sanawyň birinji ýerinden başlandy';

  @override
  String get warnFarFromStart =>
      'Siz Hytaýda däl: sanawyň birinji ýerinden başlandy';

  @override
  String get addSamplePlaces => 'Synag ýerlerini goş';

  @override
  String get errInvalidKey => 'Açar dogry däl';

  @override
  String get errQuota => 'Google çägi doldy';

  @override
  String get errNetwork => 'Baglanyşyk ýok';

  @override
  String get errNoPlaces => 'Ilki ýer goşuň';

  @override
  String get checkUpdate => 'Täzelenmäni barla';

  @override
  String currentVersion(String v) {
    return 'Wersiýa: $v';
  }

  @override
  String get upToDate => 'Siz iň täze wersiýada';

  @override
  String updateAvailable(String v) {
    return 'Täze wersiýa: $v';
  }

  @override
  String get downloadUpdate => 'Ýükle';

  @override
  String downloading(int p) {
    return 'Ýüklenýär… $p%';
  }

  @override
  String get updateError => 'Täzelenmäni barlap bolmady';

  @override
  String get downloadError => 'Ýükläp bolmady';

  @override
  String get holdToDelete => 'Pozmak üçin basyp saklaň';

  @override
  String get deletedDone => 'Pozuldy';

  @override
  String placesSummary(int n, int m) {
    return '$n ýer · $m baryldy';
  }

  @override
  String get welcome => 'Hoş geldiňiz';

  @override
  String get errAllVisited => 'Ähli ýerlere baryldy';

  @override
  String get visited => 'Baryldy';

  @override
  String get markVisited => 'Baryldy diýip belle';

  @override
  String get photos => 'Suratlar';

  @override
  String get takePhoto => 'Surat çek';

  @override
  String get fromGallery => 'Galereýadan';

  @override
  String get deletePhoto => 'Suraty poz';

  @override
  String get errOther => 'Bir zat ýalňyş boldy';

  @override
  String durMinutes(int m) {
    return '$m min';
  }

  @override
  String durHoursMinutes(int h, int m) {
    return '$h sag $m min';
  }

  @override
  String meters(int m) {
    return '$m m';
  }

  @override
  String kilometers(String km) {
    return '$km km';
  }

  @override
  String get documents => 'Resminamalar';

  @override
  String get addFile => 'Faýl goş';

  @override
  String get files => 'Faýllar';

  @override
  String get filesEmpty => 'Faýl ýok';

  @override
  String get filterAll => 'Ählisi';

  @override
  String deleteFileConfirm(String name) {
    return '«$name» faýly pozulsynmy?';
  }

  @override
  String get fileOpenError => 'Faýly açyp bolmady';

  @override
  String get filePassword => 'Faýl açar sözi bilen goralan';

  @override
  String get password => 'Açar söz';

  @override
  String get wrongPassword => 'Açar söz nädogry';

  @override
  String get open => 'Aç';

  @override
  String get search => 'Gözleg';

  @override
  String get loading => 'Ýüklenýär…';

  @override
  String get catHotel => 'Myhmanhana';

  @override
  String get showAddress => 'Adresi görkez';

  @override
  String get copyAddress => 'Salgyny göçür';

  @override
  String get copyCoords => 'Koordinaty göçür';

  @override
  String get copied => 'Göçürildi';

  @override
  String get phone => 'Telefon';

  @override
  String get nameEn => 'Ady (iňlisçe)';

  @override
  String get nameZh => 'Ady (hytaýça)';

  @override
  String get addressEn => 'Salgy (iňlisçe)';

  @override
  String get addressZh => 'Salgy (hytaýça)';

  @override
  String get namesAndAddresses => 'Atlar we salgylar';

  @override
  String get tripStart => 'Syýahatyň başlangyjy';

  @override
  String get departure => 'Uçuş';

  @override
  String get ashgabatAirport => 'Aşgabat halkara howa menzili';

  @override
  String get arrivalQuestion => 'Hytaýda haýsy howa menziline gonýarsyňyz?';

  @override
  String get airportSearchHint => 'Ady, şäheri ýa-da kody (CAN)';

  @override
  String get addByCoords => 'Koordinat bilen goş';

  @override
  String get airportName => 'Howa menziliniň ady';

  @override
  String get firstQuestion => 'Ilki nirä barjak?';

  @override
  String get firstFromList => 'Sanawdan';

  @override
  String get firstNewPlace => 'Täze myhmanhana ýa-da ýer';

  @override
  String get firstOnMap => 'Kartadan saýla';

  @override
  String get pickOnMapHint => 'Kartada basyp saklaň';

  @override
  String get later => 'Soňrak';

  @override
  String get showOnMap => 'Kartada görkez';

  @override
  String get reasonFirstDestination => 'Ilkinji barjak ýeriňiz';

  @override
  String get warnStartAirport => 'Ýeriňiz belli däl: howa menzilinden başlandy';

  @override
  String get locationWhyTitle => 'Ýeriňiz';

  @override
  String get locationWhy =>
      'Ýeriňiz diňe häzir duran ýeriňizden ugur düzmek üçin gerek. Ol hiç ýere iberilmeýär.';

  @override
  String get continueBtn => 'Dowam et';

  @override
  String get noPlacesYet => 'Entek ýer ýok';

  @override
  String get notChosen => 'Saýlanmady';

  @override
  String get placeDetails => 'Giňişleýin';

  @override
  String get showWholeRoute => 'Bütin ugry görkez';

  @override
  String get close => 'Ýap';

  @override
  String get startChange => 'Başlangyjy üýtget';

  @override
  String get startTitle => 'Ugur nireden başlasyn?';

  @override
  String get startFromGps => 'Telefonyň ýeri';

  @override
  String get chosenStart => 'Saýlanan nokat';

  @override
  String get searchGoogle => 'Google-da gözle';

  @override
  String get addFromLibrary => 'Kitaphanadan saýla';

  @override
  String get unlinkFile => 'Ýerden aýyr';

  @override
  String get library => 'Kitaphana';

  @override
  String get mapTab => 'Karta';

  @override
  String get addDocument => 'Resminama goş';

  @override
  String get librarySearchHint => 'Resminama gözle';

  @override
  String get contentCategories => 'Kategoriýalar';

  @override
  String get recentlyAdded => 'Täze goşulanlar';

  @override
  String get recentlyOpened => 'Soňky açylanlar';

  @override
  String get favorites => 'Halanlarym';

  @override
  String get allDocuments => 'Ähli resminamalar';

  @override
  String get gridView => 'Tor görnüşi';

  @override
  String get listView => 'Sanaw görnüşi';

  @override
  String get sortBy => 'Tertiple';

  @override
  String get sortName => 'Ady boýunça';

  @override
  String get sortAdded => 'Goşulan senesi boýunça';

  @override
  String get sortOpened => 'Soňky açylan boýunça';

  @override
  String get sortSize => 'Ölçegi boýunça';

  @override
  String get sortCategory => 'Kategoriýa boýunça';

  @override
  String get filterRecent => 'Soňky 7 gün';

  @override
  String get libraryEmpty => 'Kitaphana boş. «Resminama goş» bilen başlaň';

  @override
  String get catCompany => 'Kompaniýa maglumatlary';

  @override
  String get catCatalog => 'Önüm kataloglary';

  @override
  String get catPrices => 'Bahalar we teklipler';

  @override
  String get catContracts => 'Şertnamalar we ylalaşyklar';

  @override
  String get catTechnical => 'Tehniki resminamalar';

  @override
  String get catFinancial => 'Maliýe resminamalary';

  @override
  String get catTravel => 'Syýahat resminamalary';

  @override
  String get manageCategories => 'Kategoriýalary dolandyr';

  @override
  String get newCategory => 'Täze kategoriýa';

  @override
  String get categoryName => 'Kategoriýanyň ady';

  @override
  String get rename => 'Adyny üýtget';

  @override
  String deleteCategoryConfirm(String name) {
    return '«$name» kategoriýasy pozulsynmy? Resminamalary «Başga» geçer.';
  }

  @override
  String get openDocument => 'Resminamany aç';

  @override
  String get editInfo => 'Maglumaty üýtget';

  @override
  String get addFavorite => 'Halanlaryma goş';

  @override
  String get removeFavorite => 'Halanlarymdan aýyr';

  @override
  String get linkToPlace => 'Ýere bagla';

  @override
  String get deleteDocument => 'Resminamany poz';

  @override
  String deleteDocConfirm(String name) {
    return '«$name» kitaphanadan doly pozulsynmy? Ähli ýer baglanyşyklary hem aýrylar.';
  }

  @override
  String get fieldTitle => 'Ady';

  @override
  String get fieldDescription => 'Düşündiriş';

  @override
  String get fieldTags => 'Bellikler (otur bilen)';

  @override
  String get fieldCategory => 'Kategoriýa';

  @override
  String get fieldFormat => 'Görnüşi';

  @override
  String get fieldSize => 'Ölçegi';

  @override
  String get fieldAdded => 'Goşulan senesi';

  @override
  String get fieldFileName => 'Faýlyň ady';

  @override
  String get linkedPlaces => 'Bagly ýerler';

  @override
  String get noLinkedPlaces => 'Hiç bir ýere bagly däl';

  @override
  String get noPlacesToLink => 'Baglamak üçin ýer ýok';

  @override
  String lastOpenedOn(String date) {
    return 'Açylan: $date';
  }

  @override
  String get tags => 'Bellikler';

  @override
  String continuePage(int n) {
    return 'Dowam et: $n-nji sahypa';
  }

  @override
  String continueSlide(int n) {
    return 'Dowam et: $n-nji slaýd';
  }

  @override
  String get storageTitle => 'Resminama ammary';

  @override
  String get storageCount => 'Resminamalar';

  @override
  String get storageUsed => 'Eýelän ýeri';

  @override
  String storageMissing(int n) {
    return 'Faýly tapylmadyk: $n';
  }

  @override
  String regionPlaces(int n) {
    return 'Saklanan ýerler: $n';
  }

  @override
  String get regionNoPlaces => 'Bu welaýatda saklanan ýer ýok';

  @override
  String get showPlaces => 'Ýerleri görkez';

  @override
  String get hidePlaces => 'Ýerleri gizle';

  @override
  String get myLocationBtn => 'Meniň ýerim';

  @override
  String get wholeChina => 'Bütin Hytaý';

  @override
  String get compassNorth => 'Demirgazyga öwür';

  @override
  String get locationUnavailable => 'Ýeriňizi tapyp bolmady';

  @override
  String get mapSearchHint => 'Welaýat, şäher ýa-da ýer';

  @override
  String get hitPlace => 'Saklanan ýer';

  @override
  String get hitProvince => 'Welaýat';

  @override
  String get hitCity => 'Şäher';

  @override
  String sheetSummary(int remaining, int visited) {
    return '$remaining galan · $visited baryldy';
  }

  @override
  String routeTotal(String text) {
    return 'Ugur: $text';
  }

  @override
  String get qaTab => 'Soraglar';

  @override
  String get qaSearchHint => 'Soraglary gözle';

  @override
  String get qaAdd => 'Sorag goş';

  @override
  String get qaEmpty =>
      'Heniz sorag ýok. «Sorag goş» basyp, öz soragyňyzy ýazyň.';

  @override
  String get qaNoGroup => 'Toparsyz';

  @override
  String get qaGroups => 'Toparlar';

  @override
  String get qaManageGroups => 'Toparlary dolandyr';

  @override
  String get qaNewGroup => 'Täze topar';

  @override
  String get qaEditGroup => 'Topary üýtget';

  @override
  String get qaGroupName => 'Toparyň ady';

  @override
  String get qaGroupsEmpty => 'Heniz topar ýok';

  @override
  String get qaDescription => 'Düşündiriş';

  @override
  String qaDeleteGroupConfirm(String name) {
    return '«$name» topary pozulsynmy? Soraglar toparsyz galar.';
  }

  @override
  String get qaNewQuestion => 'Täze sorag';

  @override
  String get qaEditQuestion => 'Soragy üýtget';

  @override
  String get qaQuestionTitle => 'Sorag';

  @override
  String get qaAnswerType => 'Jogap görnüşi';

  @override
  String get typeYesNo => 'Hawa / Ýok';

  @override
  String get typeShortText => 'Gysga tekst';

  @override
  String get typeLongText => 'Uzyn tekst';

  @override
  String get typeNumber => 'San';

  @override
  String get typeSingleChoice => 'Bir saýlaw';

  @override
  String get typeMultiChoice => 'Birnäçe saýlaw';

  @override
  String get typeDate => 'Sene';

  @override
  String get qaOptions => 'Saýlawlar';

  @override
  String get qaAddOption => 'Saýlaw goş';

  @override
  String qaOptionN(int n) {
    return '$n. saýlaw';
  }

  @override
  String get qaGroup => 'Topar';

  @override
  String get qaTags => 'Tegler';

  @override
  String get qaTagsHint => 'Otur bilen: baha, nusga';

  @override
  String get qaPriority => 'Möhümlik';

  @override
  String get prioNone => 'Ýok';

  @override
  String get prioLow => 'Pes';

  @override
  String get prioMedium => 'Orta';

  @override
  String get prioHigh => 'Ýokary';

  @override
  String get qaRequired => 'Hökmany';

  @override
  String get qaTitleRequired => 'Soragy ýazyň';

  @override
  String get qaOptionsMin => 'Iň az 2 saýlaw gerek';

  @override
  String get qaDuplicate => 'Nusgala';

  @override
  String get qaEdit => 'Üýtget';

  @override
  String get qaDeleteQuestionConfirm =>
      'Sorag pozulsynmy? Ol ähli ýerlerden aýrylar; geçen duşuşyklaryň jogaplary saklanar.';

  @override
  String qaUsedIn(int n) {
    return '$n ýerde';
  }

  @override
  String get lqQuestions => 'Bu ýeriň soraglary';

  @override
  String get lqEmpty =>
      'Bu ýere heniz sorag goşulmady. Kitaphanadan saýlaň ýa-da täze sorag ýazyň.';

  @override
  String get lqPick => 'Kitaphanadan saýla';

  @override
  String lqPickAdd(int n) {
    return 'Goş ($n)';
  }

  @override
  String get lqPickEmpty => 'Kitaphanada goşup boljak sorag ýok';

  @override
  String get lqNewOnly => 'Diňe şu ýer üçin sorag';

  @override
  String get lqEditOnly => 'Diňe şu ýer üçin üýtget';

  @override
  String get lqRemove => 'Bu ýerden aýyr';

  @override
  String get lqOnlyHere => 'Diňe şu ýer';

  @override
  String get lqStart => 'Duşuşygy başla';

  @override
  String get lqPlan => 'Meýilleşdir';

  @override
  String get lqVisits => 'Duşuşyklar';

  @override
  String get lqNoVisits => 'Heniz duşuşyk ýok';

  @override
  String get visitTitleLabel => 'Ady (hökmany däl)';

  @override
  String get visitDateLabel => 'Senesi';

  @override
  String get visitUntitled => 'Duşuşyk';

  @override
  String get visitDeleteConfirm =>
      'Duşuşyk pozulsynmy? Jogaplar we suratlar pozular; Kitaphananyň resminamalary galar.';

  @override
  String get statusPlanned => 'Meýilleşdirildi';

  @override
  String get statusInProgress => 'Dowam edýär';

  @override
  String get statusCompleted => 'Tamamlandy';

  @override
  String get statusCancelled => 'Ýatyryldy';

  @override
  String placeQaSummary(int q, int v) {
    return '$q sorag · $v duşuşyk';
  }

  @override
  String get visitBegin => 'Başla';

  @override
  String get visitComplete => 'Duşuşygy tamamla';

  @override
  String visitCompleteConfirm(int n) {
    return '$n hökmany sorag jogapsyz. Şonda-da tamamlansynmy?';
  }

  @override
  String get visitCompleteAnyway => 'Tamamla';

  @override
  String get visitNotes => 'Duşuşyk boýunça bellik';

  @override
  String get visitSaved => 'Ýatda saklandy';

  @override
  String visitRequiredLeft(int n) {
    return 'Hökmany galan: $n';
  }

  @override
  String get visitNoQuestions => 'Bu duşuşykda sorag ýok';

  @override
  String get visitStatus => 'Ýagdaýy';

  @override
  String get visitEdit => 'Duşuşygy üýtget';

  @override
  String get answerYes => 'Hawa';

  @override
  String get answerNo => 'Ýok';

  @override
  String get answerNa => 'Degişli däl';

  @override
  String get answerTextHint => 'Jogap';

  @override
  String get answerUnit => 'Birlik';

  @override
  String get answerNumberInvalid => 'San ýazyň';

  @override
  String get answerPickDate => 'Sene saýla';

  @override
  String get answerNote => 'Bellik';

  @override
  String get followUp => 'Täzeden gerek';

  @override
  String get followUpDate => 'Möhleti';

  @override
  String get followUpNote => 'Näme etmeli';

  @override
  String get followUpDone => 'Ýerine ýetirildi';

  @override
  String get attachDoc => 'Resminama birikdir';

  @override
  String get attachNewDoc => 'Täze resminama goş';

  @override
  String get docMissing => 'Resminama tapylmady';

  @override
  String get removeAttachment => 'Aýyr';

  @override
  String get qaTabFollowUps => 'Garaşylýanlar';

  @override
  String get qaVisitSearchHint => 'Jogaplarda, belliklerde, ýerlerde gözle';

  @override
  String get qaNoFollowUps => 'Garaşylýan iş ýok';

  @override
  String sumAnswered(int n) {
    return 'Jogaply: $n';
  }

  @override
  String sumNa(int n) {
    return 'Degişli däl: $n';
  }

  @override
  String sumUnanswered(int n) {
    return 'Jogapsyz: $n';
  }

  @override
  String sumFollowUps(int n) {
    return 'Täzeden gerek: $n';
  }

  @override
  String sumPhotos(int n) {
    return 'Surat: $n';
  }

  @override
  String sumDocs(int n) {
    return 'Resminama: $n';
  }

  @override
  String get compareTitle => 'Deňeşdir';

  @override
  String get comparePick => 'Haýsy duşuşyk bilen deňeşdirmeli?';

  @override
  String get compareNoOther => 'Bu ýerde başga duşuşyk ýok';

  @override
  String get compareChanged => 'Üýtgedi';

  @override
  String get visitLocked =>
      'Duşuşyk ýapyk: jogaplary üýtgetmek üçin täzeden açyň';

  @override
  String get visitReopen => 'Täzeden aç';

  @override
  String get qaArchive => 'Arhiw';

  @override
  String get qaArchiveEmpty => 'Arhiwde sorag ýok';

  @override
  String get qaRestore => 'Dikelt';

  @override
  String get compareSamePlace => 'Şu ýer';

  @override
  String get compareOtherPlaces => 'Beýleki ýerler';

  @override
  String whatsNewTitle(String v) {
    return 'Täzelendi ($v): näme üýtgedi';
  }

  @override
  String get updateNow => 'Täzele';

  @override
  String get procTab => 'Satyn alyş';

  @override
  String get procAddProject => 'Taslama goş';

  @override
  String get procNewProject => 'Täze taslama';

  @override
  String get procEditProject => 'Taslamany üýtget';

  @override
  String get procEmpty => 'Heniz taslama ýok. «Taslama goş» basyp başlaň';

  @override
  String get procArchivedEmpty => 'Arhiwde taslama ýok';

  @override
  String get procActive => 'Işjeň';

  @override
  String get procName => 'Taslamanyň ady';

  @override
  String get procRef => 'Taslamanyň belgisi';

  @override
  String get procDescription => 'Düşündiriş';

  @override
  String get procDeadline => 'Möhlet';

  @override
  String get procNoDeadline => 'Möhletsiz';

  @override
  String procCreated(String d) {
    return 'Döredildi: $d';
  }

  @override
  String get procStatus => 'Ýagdaýy';

  @override
  String get procArchive => 'Arhiwe geçir';

  @override
  String get procStatusDraft => 'Garalama';

  @override
  String get procStatusPreparation => 'Taýýarlyk';

  @override
  String get procStatusEvaluation => 'Üpjünçileri bahalandyrmak';

  @override
  String get procStatusComparison => 'Deňeşdirme';

  @override
  String get procStatusDecisionPending => 'Karar garaşylýar';

  @override
  String get procStatusCompleted => 'Tamamlandy';

  @override
  String get procStatusArchived => 'Arhiwde';

  @override
  String get procCompany => 'Kompaniýa';

  @override
  String get coName => 'Kompaniýanyň ady';

  @override
  String get coEmail => 'E-poçta';

  @override
  String get coLogo => 'Logo';

  @override
  String get coLogoPick => 'Logo saýla';

  @override
  String get coLogoRemove => 'Logony aýyr';

  @override
  String get coHint =>
      'Bu maglumatlar Word, Excel we PowerPoint hasabatlarynda ulanylýar';

  @override
  String get procLines => 'Liniýalar';

  @override
  String get procAddLine => 'Liniýa goş';

  @override
  String get procNewLine => 'Täze liniýa';

  @override
  String get procEditLine => 'Liniýany üýtget';

  @override
  String get procLinesEmpty => 'Entek liniýa ýok';

  @override
  String procArchivedLines(int n) {
    return 'Arhiwdäki liniýalar ($n)';
  }

  @override
  String get procLocked =>
      'Taslama tamamlandy ýa-da arhiwde: üpjünçileri üýtgedip bolmaýar';

  @override
  String get lineName => 'Liniýanyň ady';

  @override
  String get lineRequirements => 'Tehniki talaplar';

  @override
  String get lineCapacity => 'Maksat önümçilik kuwwaty';

  @override
  String get lineBudget => 'Býujet';

  @override
  String get lineCurrency => 'Pul birligi';

  @override
  String get lineDelete => 'Liniýany poz';

  @override
  String lineDeleteConfirm(String name, int n) {
    return '«$name» liniýasy pozulsynmy? Üpjünçiler bu liniýadan aýrylar ($n); olaryň maglumatlary Üpjünçiler sanawynda galar.';
  }

  @override
  String get lineArchivedNote => 'Bu liniýa arhiwde';

  @override
  String get suppliers => 'Üpjünçiler';

  @override
  String get supAdd => 'Üpjünçi goş';

  @override
  String get supNew => 'Täze üpjünçi';

  @override
  String get supEdit => 'Üpjünçini üýtget';

  @override
  String get supEmpty => 'Entek üpjünçi ýok';

  @override
  String get supArchivedEmpty => 'Arhiwde üpjünçi ýok';

  @override
  String get supSearchHint => 'Üpjünçi gözle';

  @override
  String get supLineEmpty => 'Bu liniýada entek üpjünçi ýok';

  @override
  String get supNameZh => 'Hytaýça ady';

  @override
  String get supNameEn => 'Iňlisçe ady';

  @override
  String get supAddressZh => 'Hytaýça salgy';

  @override
  String get supAddressEn => 'Iňlisçe salgy';

  @override
  String get supCountry => 'Ýurt';

  @override
  String get supCity => 'Şäher';

  @override
  String get supContact => 'Habarlaşmaly adam';

  @override
  String get supPosition => 'Wezipesi';

  @override
  String get supPlace => 'Kartadaky ýeri';

  @override
  String get supNoPlace => 'Baglanmadyk';

  @override
  String supInOtherLine(String line) {
    return 'Bu üpjünçi şu taslamada eýýäm «$line» liniýasynda. Bir taslamada üpjünçi diňe bir liniýada bolup bilýär.';
  }

  @override
  String supInLineShort(String line) {
    return 'Eýýäm liniýada: $line';
  }

  @override
  String supRemoveConfirm(String name) {
    return '«$name» bu liniýadan aýrylsynmy? Üpjünçiniň maglumatlary galar.';
  }

  @override
  String get supUsage => 'Gatnaşýan liniýalary';

  @override
  String get supNotUsed => 'Hiç bir liniýada ýok';

  @override
  String get supDelete => 'Üpjünçini poz';

  @override
  String supDeleteConfirm(String name) {
    return '«$name» üpjünçisi pozulsynmy?';
  }

  @override
  String get supInUse =>
      'Bu üpjünçi liniýalarda ulanylýar, ony pozup bolmaýar. Arhiwe geçirip bilersiňiz.';

  @override
  String supCount(int n) {
    return 'Üpjünçi: $n';
  }

  @override
  String get formTitle => 'Soragnama';

  @override
  String get formEmpty => 'Soragnamada entek sorag ýok';

  @override
  String get formPublish => 'Wersiýany tassykla';

  @override
  String formPublishConfirm(int n) {
    return '$n-nji wersiýa tassyklanandan soň üýtgemeýär. Bu liniýanyň ähli üpjünçileri şu wersiýany alar. Dowam etmelimi?';
  }

  @override
  String formDraftBanner(int n) {
    return '$n-nji wersiýa — garalama (entek tassyklanmadyk)';
  }

  @override
  String formCurrent(int n, String d) {
    return 'Hereketdäki wersiýa: $n ($d)';
  }

  @override
  String get formNoVersion => 'Entek tassyklanan wersiýa ýok';

  @override
  String get formDiscard => 'Garalamany ýatyr';

  @override
  String get formVersions => 'Wersiýalar';

  @override
  String formVersionN(int n) {
    return '$n-nji wersiýa';
  }

  @override
  String formQuestionsN(int n) {
    return '$n sorag';
  }

  @override
  String get formEditHint =>
      'Üýtgeşmeler täze wersiýanyň garalamasyna ýazylýar; tassyklanan wersiýa üýtgemeýär.';

  @override
  String get formExtras => 'Üpjünçilere goşmaça soraglar';

  @override
  String get formExtrasHint =>
      'Diňe bir üpjünçä berilýär we umumy deňeşdirmä girmeýär.';

  @override
  String get formExtraAdd => 'Goşmaça sorag';

  @override
  String get formPickTitle => 'Soraglary saýlaň';

  @override
  String formPickAdd(int n) {
    return 'Goş ($n)';
  }

  @override
  String get formInForm => 'Eýýäm goşuldy';

  @override
  String get formLibraryEmpty =>
      'Soraglar kitaphanasy boş. Täze sorag dörediň.';

  @override
  String get formLocked =>
      'Soragnamany üýtgedip bolmaýar: taslama ýapyk ýa-da liniýa arhiwde';

  @override
  String get qaUnit => 'Ölçeg birligi';

  @override
  String get formWord => 'Word';

  @override
  String get formWordDraftQ =>
      'Garalama entek tassyklanmadyk. Word haýsy wersiýa bilen taýýarlansyn?';

  @override
  String get formWordPublishAndMake => 'Tassykla we taýýarla';

  @override
  String formWordUseCurrent(int n) {
    return '$n-nji wersiýa bilen';
  }

  @override
  String formWordReady(String name) {
    return 'Word taýýar we Kitaphana goşuldy: $name';
  }

  @override
  String get formWordSave => 'Telefona sakla';

  @override
  String get formWordSaved => 'Saklandy';

  @override
  String get formWordOpen => 'Aç';

  @override
  String formWordIssued(int n, String d) {
    return 'Word: $n-nji wersiýa, $d';
  }

  @override
  String get formWordNoVersion => 'Ilki soragnamanyň wersiýasyny tassyklaň';

  @override
  String get wordTitle => 'Tehniki soragnama';

  @override
  String get wordDate => 'Senesi';

  @override
  String get wordIntro =>
      'Jogaplaryňyzy soraglaryň aşagyndaky meýdançalara ýazyň. Soraglaryň belgilerini we kodlaryny ([Q-…]) üýtgetmäň.';

  @override
  String get wordPlaceholder => 'Jogabyňyzy şu ýere ýazyň';

  @override
  String get wordYesNo => 'Hawa / Ýok';

  @override
  String get wordChooseOne => 'Birini saýlaň';

  @override
  String get wordChooseMany => 'Birnäçesini saýlap bolýar';

  @override
  String get wordDateHint => 'Senesi (gg.aa.ýýýý)';

  @override
  String get wordNumberHint => 'San';

  @override
  String get wordNoGroup => 'Umumy';

  @override
  String get wordSupplier => 'Üpjünçi';

  @override
  String get wordVersion => 'Soragnamanyň wersiýasy';

  @override
  String get formImport => 'Jogaby al';

  @override
  String formAnswered(int v, int n, int total) {
    return 'Jogaplar ($v-nji wersiýa): $n / $total';
  }

  @override
  String get impTitle => 'Jogaplary barlamak';

  @override
  String get impMatched => 'Täze jogaplar';

  @override
  String get impOverwrite => 'Öňki jogapdan tapawutly';

  @override
  String get impSame => 'Üýtgemedik';

  @override
  String get impAmbiguous => 'Düşnüksiz jogaplar';

  @override
  String get impMissing => 'Faýlda jogapsyz';

  @override
  String get impUnrecognized => 'Artykmaç meýdançalar (soragnamada ýok)';

  @override
  String get impOld => 'Öňki';

  @override
  String get impNew => 'Täze';

  @override
  String get impKeepAsNote => 'Teksti bellik hökmünde sakla';

  @override
  String impSave(int n) {
    return 'Tassykla we sakla ($n)';
  }

  @override
  String impSaved(int n) {
    return '$n jogap saklandy';
  }

  @override
  String get impNoProps =>
      'Faýlda soragnamanyň maglumatlary ýok: soraglar [Q-…] kodlary boýunça tapyldy.';

  @override
  String get impByRefs =>
      'Jogap meýdançalary tapylmady: jogaplar [Q-…] kodlary boýunça okaldy. Üns bilen barlaň.';

  @override
  String impVersion(int v) {
    return '$v-nji wersiýa boýunça jogap';
  }

  @override
  String impFile(String name) {
    return 'Faýl: $name';
  }

  @override
  String get errNotDocx => 'Word (.docx) faýlyny saýlaň';

  @override
  String get errUnreadable => 'Faýly okap bolmady ýa-da ol zaýalanan';

  @override
  String errOtherSupplier(String name) {
    return 'Bu faýl başga üpjünçiniň soragnamasy ($name). Jogaplar garyşmasyn diýip alynmady.';
  }

  @override
  String get errOtherLine => 'Bu faýl başga liniýanyň soragnamasy.';

  @override
  String get errUnknownVersion => 'Faýldaky soragnamanyň wersiýasy tapylmady.';

  @override
  String get errNoQuestions => 'Faýlda soragnamanyň soraglary tapylmady.';

  @override
  String get errLocked =>
      'Taslama ýapyk ýa-da liniýa elýeterli däl: jogaplar kabul edilmeýär.';

  @override
  String get supHasAnswers =>
      'Bu üpjünçiniň bu liniýada jogaplary bar: aýryp bolmaýar.';

  @override
  String get lineHasAnswers =>
      'Bu liniýada üpjünçileriň jogaplary ýa-da teklipleri bar: pozup bolmaýar, arhiwe geçirip bilersiňiz.';

  @override
  String get fmAnswers => 'Jogaplar';

  @override
  String get fmExtra => 'Goşmaça';

  @override
  String get qtTitle => 'Teklipler';

  @override
  String qtCount(int n) {
    return 'Teklipler: $n';
  }

  @override
  String get qtEmpty =>
      'Häzirlikçe teklip ýok. Üpjünçiniň baha teklibini goşuň.';

  @override
  String get qtAdd => 'Teklip goş';

  @override
  String get qtNew => 'Täze teklip';

  @override
  String get qtEdit => 'Teklip';

  @override
  String get qtNumber => 'Teklibiň belgisi';

  @override
  String get qtDate => 'Senesi';

  @override
  String get qtValid => 'Hereket edýän möhleti';

  @override
  String get qtTotal => 'Jemi baha';

  @override
  String get qtCurrency => 'Pul birligi';

  @override
  String get qtItems => 'Bahanyň düzümi';

  @override
  String get qtItemEquipment => 'Enjam';

  @override
  String get qtItemTransport => 'Daşamak';

  @override
  String get qtItemInstallation => 'Gurnamak';

  @override
  String get qtItemCommissioning => 'Işe girizmek';

  @override
  String get qtItemTraining => 'Okatmak';

  @override
  String get qtItemTax => 'Salgyt';

  @override
  String get qtItemOther => 'Başga';

  @override
  String qtSumOfItems(String sum) {
    return 'Düzümiň jemi: $sum';
  }

  @override
  String get qtMixedCurrency =>
      'Düzümde dürli pul birlikleri bar: jemi bahany elde ýazyň.';

  @override
  String get qtPayment => 'Töleg şertleri';

  @override
  String get qtDelivery => 'Getiriş möhleti';

  @override
  String get qtWarranty => 'Kepillik';

  @override
  String get qtNotes => 'Bellikler';

  @override
  String get qtDocs => 'Resminamalar';

  @override
  String get qtDocAdd => 'Resminama goş';

  @override
  String get qtDeleteConfirm =>
      'Bu teklibi pozmalymy? Resminamalar Kitaphanada galar.';

  @override
  String get supHasQuotes =>
      'Bu üpjünçiniň bu liniýada teklipleri bar: aýryp bolmaýar.';

  @override
  String get curTitle => 'Pul birligi we kurslar';

  @override
  String get curMain => 'Deňeşdirmegiň pul birligi';

  @override
  String get curHint =>
      'Teklipleriň bahalary siziň kurslaryňyz boýunça şu pul birligine geçirilýär. Kurs ýok bolsa dürli pul birlikleri deňeşdirilmeýär.';

  @override
  String curRate(String cur) {
    return '1 $cur =';
  }

  @override
  String get curOther => 'Başga pul birligi';

  @override
  String get curAdd => 'Goş';

  @override
  String get curNone => 'Bellenmedik';

  @override
  String curSummary(String cur, int n) {
    return '$cur · kurslar: $n';
  }

  @override
  String get cmpTitle => 'Deňeşdirmek';

  @override
  String get cmpCardHint => 'Üpjünçileriň jogaplary we teklipleri ýanaşyk';

  @override
  String get cmpCommon => 'Umumy soraglar';

  @override
  String get cmpPartial => 'Diňe käbir üpjünçilere berlen soraglar';

  @override
  String get cmpMixed =>
      'Üpjünçiler soragnamanyň dürli wersiýalaryna jogap berdi: hemme wersiýada bolmadyk soraglar aýratyn görkezilýär.';

  @override
  String get cmpMissing => 'Jogap ýok';

  @override
  String get cmpNotAsked => 'Soralmady';

  @override
  String get cmpCommercial => 'Täjirçilik teklibi';

  @override
  String cmpPriceIn(String cur) {
    return 'Baha, $cur';
  }

  @override
  String get cmpNoRate => 'Kurs ýok';

  @override
  String get cmpNoQuote => 'Teklip ýok';

  @override
  String get cmpFilterAll => 'Hemmesi';

  @override
  String get cmpFilterDiff => 'Tapawutlylar';

  @override
  String get cmpFilterMissing => 'Jogapsyzlar';

  @override
  String get cmpUnitsDiffer => 'Ölçegler dürli: san boýunça deňeşdirilmeýär';

  @override
  String get cmpNoSuppliers => 'Deňeşdirmek üçin üpjünçi ýok';

  @override
  String get cmpNoRows => 'Görkezmek üçin sorag ýok';

  @override
  String get cmpQuestion => 'Sorag';

  @override
  String get evTitle => 'Baha bermek';

  @override
  String get evScale => 'Bal ölçegi';

  @override
  String get evScaleLocked => 'Ballar goýlandan soň ölçeg üýtgemeýär.';

  @override
  String get evCriteria => 'Kriteriýler';

  @override
  String get evAdd => 'Kriteriý goş';

  @override
  String get evCriterion => 'Kriteriý';

  @override
  String get evName => 'Ady';

  @override
  String get evWeight => 'Agramy, %';

  @override
  String get evDirHigher => 'Köp bolsa gowy';

  @override
  String get evDirLower => 'Az bolsa gowy';

  @override
  String get evLink => 'Maglumat bilen baglanyşyk';

  @override
  String get evLinkNone => 'Diňe elde';

  @override
  String get evLinkPrice => 'Teklibiň bahasy';

  @override
  String get evLinkQuestion => 'San soragy';

  @override
  String get evNoNumberQuestions => 'Soragnamada san soraglary ýok';

  @override
  String evWeightSum(String sum) {
    return 'Agramlaryň jemi: $sum%';
  }

  @override
  String get evWeightBad => 'Agramlaryň jemi 100% bolmaly.';

  @override
  String get evIncomplete => 'Baha bermek tamamlanmady';

  @override
  String evMissingN(int n) {
    return '$n bal ýok';
  }

  @override
  String get evResult => 'Netije';

  @override
  String get evNoCriteria =>
      'Kriteriý ýok. Kriteriýleri we olaryň agramyny özüňiz goşuň.';

  @override
  String get evSuggest => 'Ballary teklip et';

  @override
  String evSuggested(int n) {
    return '$n bal goýuldy. Barlap görüň.';
  }

  @override
  String get evNothingToSuggest =>
      'Teklip etmek üçin deňeşdirip bolýan maglumat ýok';

  @override
  String get evScoreNote => 'Düşündiriş';

  @override
  String get evDeleteConfirm => 'Kriteriýi we onuň ballaryny pozmalymy?';

  @override
  String get evHint => 'Netije diňe kömek: karary siz berýärsiňiz.';

  @override
  String get evBadWeight => 'Agram 0-dan 100-e çenli';

  @override
  String get decTitle => 'Karar';

  @override
  String get decNone => 'Ýeňiji saýlanmady';

  @override
  String decWinner(String name) {
    return 'Saýlanan: $name';
  }

  @override
  String get decWinnerBadge => 'Ýeňiji';

  @override
  String get decPickHint =>
      'Liniýa üçin diňe bir üpjünçi saýlanýar. Beýleki üpjünçiler we olaryň teklipleri taslamada galýar.';

  @override
  String get decStrengths => 'Güýçli taraplary';

  @override
  String get decWeaknesses => 'Gowşak taraplary';

  @override
  String get decNotes => 'Kararyň düşündirişi';

  @override
  String get decReview => 'Barlap tassyklamak';

  @override
  String get decConfirmTitle => 'Karary tassyklaň';

  @override
  String get decConfirm => 'Tassyklaýaryn';

  @override
  String decScore(String v) {
    return 'Baha: $v';
  }

  @override
  String get decScoreIncomplete => 'Baha: tamamlanmady';

  @override
  String decPrice(String v) {
    return 'Teklip bahasy: $v';
  }

  @override
  String get decOthers => 'Beýleki üpjünçiler';

  @override
  String decDate(String date) {
    return 'Karar senesi: $date';
  }

  @override
  String get decReopen => 'Karary täzeden açmak';

  @override
  String get decReopenQ =>
      'Karar täzeden açylanda häzirki karar taryhda galýar. Sebäbini ýazyň.';

  @override
  String get decReopenReason => 'Sebäbi';

  @override
  String decReopened(String date, String reason) {
    return 'Täzeden açyldy $date: $reason';
  }

  @override
  String get decHistory => 'Kararlaryň taryhy';

  @override
  String get decEvalWarn =>
      'Baha bermek tamamlanmady: karar diňe siziň pikiriňize esaslanýar.';

  @override
  String get supInDecision =>
      'Bu liniýa boýunça karar kabul edildi: üpjünçiler aýrylmaýar.';

  @override
  String get lineHasDecision =>
      'Bu liniýa boýunça karar bar: pozup bolmaýar, arhiwe geçirip bilersiňiz.';

  @override
  String get qtInDecision => 'Liniýa boýunça karar bar: teklip pozulmaýar.';

  @override
  String get mediaTitle => 'Surat we wideo';

  @override
  String get mediaEmpty => 'Häzirlikçe surat we wideo ýok';

  @override
  String get videoRecord => 'Wideo düşür';

  @override
  String get videoGallery => 'Galereýadan wideo';

  @override
  String get mediaCaption => 'Düşündiriş';

  @override
  String get mediaDeleteConfirm => 'Bu goşundyny aýyrmalymy?';

  @override
  String get videoError => 'Wideony açyp bolmady';

  @override
  String get storageVideos => 'Wideolar';

  @override
  String storageVideoUsed(int n, String size) {
    return '$n · $size';
  }

  @override
  String storageUnused(int n, String size) {
    return 'Ulanylmaýar: $n · $size';
  }

  @override
  String get storageClean => 'Ulanylmaýan wideolary poz';

  @override
  String storageCleanConfirm(int n) {
    return 'Hiç ýerde ulanylmaýan $n wideo pozular. Dowam etmelimi?';
  }

  @override
  String storageCleaned(int n) {
    return '$n wideo pozuldy';
  }

  @override
  String get storageCleanRefused =>
      'Maglumatlaryň bir bölegi okalmady: howpsuzlyk üçin wideolar pozulmady.';

  @override
  String get rpReports => 'Hasabatlar';

  @override
  String get rpAnswersTitle => 'Üpjünçiniň jogaplary';

  @override
  String get rpDecisionTitle => 'Satyn alyş karary';

  @override
  String get rpComparisonTitle => 'Üpjünçileri deňeşdirmek';

  @override
  String get rpOverview => 'Umumy syn';

  @override
  String get rpAnswer => 'Jogap';

  @override
  String get rpAttachments => 'Goşundylar';

  @override
  String rpPhotos(int n) {
    return 'Surat: $n';
  }

  @override
  String rpVideos(int n) {
    return 'Wideo: $n';
  }

  @override
  String get rpCandidates => 'Dalaşgär üpjünçiler';

  @override
  String get rpTechnical => 'Tehniki deňeşdirme';

  @override
  String get rpPrices => 'Bahalary deňeşdirmek';

  @override
  String get rpCapacity => 'Kuwwat we san görkezijileri';

  @override
  String get rpDeliveryWarranty => 'Getiriş we kepillik';

  @override
  String get rpMethodology => 'Bahalandyryş usuly';

  @override
  String get rpRanking => 'Üpjünçileriň orunlary';

  @override
  String get rpSelected => 'Saýlanan üpjünçiler';

  @override
  String get rpFinal => 'Jemleýji karar we teklipler';

  @override
  String get rpTotalScore => 'Jemi bal';

  @override
  String get rpRank => 'Orun';

  @override
  String get rpMissingInfo => 'Jogapsyz soraglar';

  @override
  String get rpOffer => 'Teklip';

  @override
  String get rpDirection => 'Ugry';

  @override
  String get rpNoData => 'Maglumat ýok';

  @override
  String rpDecidedLines(int done, int total) {
    return 'Karar kabul edilen liniýalar: $done / $total';
  }

  @override
  String rpSuppliersN(int n) {
    return 'Üpjünçiler: $n';
  }

  @override
  String get rpLocation => 'Ýerleşýän ýeri';

  @override
  String rpScaleN(int n) {
    return 'Bal ölçegi: 1–$n';
  }

  @override
  String get rpWordTemplate => 'Soragnamanyň nusgasy (Word)';

  @override
  String get rpWordDecision => 'Kararyň resminamasy (Word)';

  @override
  String get rpWordAnswers => 'Jogaplaryň hasabaty (Word)';

  @override
  String get rpWordQuote => 'Teklibiň hasabaty (Word)';

  @override
  String get rpExcel => 'Deňeşdirme tablisasy (Excel)';

  @override
  String get rpPptx => 'Prezentasiýa (PowerPoint)';

  @override
  String rpReady(String name) {
    return 'Faýl taýýar we Kitaphana goşuldy: $name';
  }

  @override
  String get trTitle => 'Doly geçirmek';

  @override
  String get trCardHint => 'Ähli maglumatlary başga telefona QR bilen geçirmek';

  @override
  String get trOneWay =>
      'Bu bir taraplaýyn çalyşmak: alýan telefonyň ähli maglumatlary ugradýan telefonyňky bilen çalşylýar. Bu sinhronlaşdyrma däl — soňky üýtgeşmeler beýleki telefona özbaşdak geçmeýär, täzeden doly geçirmek gerek.';

  @override
  String get trNetworkHint =>
      'Iki telefon bir Wi-Fi ulgamyna ýa-da biriniň hotspotyna birikmeli. Geçirilýän wagty ekranlary açyk saklaň.';

  @override
  String get trSend => 'Ähli maglumatlary ugrat';

  @override
  String get trReceive => 'Maglumatlary kabul et';

  @override
  String get trScan => 'Ugradýan telefonyň QR koduny okadyň';

  @override
  String get trShowQr =>
      'Beýleki telefonda «Maglumatlary kabul et» basyp, şu QR kody okadyň';

  @override
  String get trPreparing => 'Maglumatlar taýýarlanýar…';

  @override
  String get trWaiting => 'Beýleki telefona garaşylýar';

  @override
  String get trConnecting => 'Birikdirilýär…';

  @override
  String get trSending => 'Ugradylýar';

  @override
  String get trReceiving => 'Kabul edilýär';

  @override
  String get trImporting => 'Alnan maglumatlar barlanýar';

  @override
  String get trReplacing => 'Maglumatlar çalşylýar';

  @override
  String get trVerifying => 'Barlanýar';

  @override
  String get trCompleted => 'Geçirmek tamamlandy';

  @override
  String get trCompletedReceiver =>
      'Indi bu telefonda ugradýan telefonyň maglumatlary bar.';

  @override
  String get trCompletedSender =>
      'Beýleki telefon ähli maglumatlary aldy we barlady.';

  @override
  String get trExpired => 'Sessiýanyň möhleti gutardy. Täzeden başlaň.';

  @override
  String get trFailed => 'Geçirmek şowsuz';

  @override
  String get trDataSafe => 'Bu telefonyň öňki maglumatlary üýtgemedi.';

  @override
  String trProgress(String done, String total, int pct) {
    return '$done / $total ($pct%)';
  }

  @override
  String trFilesN(int n) {
    return 'Faýllar: $n';
  }

  @override
  String get trConfirmTitle => 'Maglumatlary çalyşmalymy?';

  @override
  String get trConfirmWarn =>
      'Bu telefondaky ähli maglumatlar (ýerler, resminamalar, soraglar, satyn alyş, suratlar, wideolar) pozulyp, ugradýan telefonyňky bilen çalşylar. Täze maglumatlar doly barlanýança hiç zat pozulmaýar.';

  @override
  String get trNow => 'Häzir';

  @override
  String get trNew => 'Täze';

  @override
  String get trPlaces => 'Ýerler';

  @override
  String get trQuestions => 'Soraglar';

  @override
  String get trVisits => 'Duşuşyklar';

  @override
  String get trProjects => 'Satyn alyş taslamalary';

  @override
  String get trPhotos => 'Suratlar';

  @override
  String get trVideos => 'Wideolar';

  @override
  String get trFiles => 'Ähli faýllar';

  @override
  String get trSize => 'Ululygy';

  @override
  String get trReplace => 'Çalyş';

  @override
  String get trRetry => 'Täzeden synanyş';

  @override
  String get trDone => 'Taýýar';

  @override
  String trSenderVersion(String v) {
    return 'Ugradýan telefondaky wersiýa: $v';
  }

  @override
  String get trErrUnreachable =>
      'Ugradýan telefona birigip bolmady. Iki telefonyň bir ulgamdadygyny barlaň.';

  @override
  String get trErrAuth => 'QR kod nädogry ýa-da başga sessiýa degişli.';

  @override
  String get trErrExpired =>
      'Bu QR kodyň möhleti gutardy. Ugradýan telefonda täzeden başlaň.';

  @override
  String trErrUpdateSender(String v) {
    return 'Ugradýan telefonda programmanyň köne wersiýasy ($v). Ony täzeläň we täzeden synanyşyň.';
  }

  @override
  String trErrUpdateReceiver(String v) {
    return 'Bu telefonda programmanyň köne wersiýasy. Ony $v wersiýa çenli täzeläň we täzeden synanyşyň.';
  }

  @override
  String get trErrNoSpace => 'Bu telefonda ýer ýetmeýär.';

  @override
  String get trErrIntegrity => 'Faýl zaýalanyp geldi. Täzeden synanyşyň.';

  @override
  String get trErrInvalid =>
      'Bu QR kod China Travel geçirmesi däl ýa-da maglumat nädogry.';

  @override
  String get trErrReplace =>
      'Maglumatlary çalşyp bolmady; öňki maglumatlar dikeldildi.';

  @override
  String get trErrCancelled => 'Ýatyryldy';

  @override
  String get trCameraError => 'Kamera açylmady';

  @override
  String get qiImport => 'Resminamadan sorag al';

  @override
  String get qiTitle => 'Soraglary barlaň';

  @override
  String get qiHint =>
      'Diňe bellenen soraglar goşular. Slaýdyň ady soragyň tegi bolar.';

  @override
  String get qiExists => 'Eýýäm bar';

  @override
  String get qiAll => 'Hemmesini belle';

  @override
  String get qiNone => 'Hemmesini aýyr';

  @override
  String qiAdd(int n) {
    return '$n soragy goş';
  }

  @override
  String qiAdded(int n) {
    return '$n sorag goşuldy';
  }

  @override
  String get qiNotPptx => 'PowerPoint (.pptx) faýlyny saýlaň.';

  @override
  String get qiUnreadable => 'Faýl okalmady ýa-da zaýalanan.';

  @override
  String get qiNoQuestions =>
      'Faýlda «Sorag» ýa-da «Вопрос» sütünli tablisa ýok.';

  @override
  String get warnBeyondEndDate => 'Rota saparyň senelerine sygmaýar';

  @override
  String get legFlight => 'Uçar';

  @override
  String get tripDates => 'Saparyň seneleri';

  @override
  String get tripDatesPick => 'Seneleri saýla';

  @override
  String get tripDatesClear => 'Seneleri aýyr';

  @override
  String get tripStages => 'Şäherleriň tertibi';

  @override
  String get tripStagesHint =>
      'Her ýer iň ýakyn şähere degişli. Rota şäherleri şu tertipde geçýär; uzak şäherleriň arasy uçar bilen.';

  @override
  String get tripStageAdd => 'Şäher goş';

  @override
  String get tripStageName => 'Şäheriň ady';

  @override
  String get tripStagePick => 'Şäher haýsy ýeriň ýanynda?';

  @override
  String get presetAdd => 'Zawod saparyny goş';

  @override
  String presetAdded(int n) {
    return '$n ýer goşuldy';
  }

  @override
  String get docDownload => 'Faýllara ýükle';

  @override
  String get docDownloadAll => 'Ählisini ýükle (ZIP)';

  @override
  String get docDownloadFailed => 'Faýly saklap bolmady';

  @override
  String get catLocation => 'Ýer';

  @override
  String get critReject => '✗ Kabul edip bilmeýäris';

  @override
  String get critAccept => '✓ Kabul edýäris';

  @override
  String verdictCounts(int a, int r) {
    return '✓ $a · ✗ $r';
  }

  @override
  String get freeVisitNew => 'Täze duşuşyk';

  @override
  String get freeVisitTitle => 'Ady (mysal: firmanyň ady)';

  @override
  String freeVisitStart(int n) {
    return 'Başla ($n)';
  }

  @override
  String get freeVisitPick => 'Soraglary saýlaň';

  @override
  String get vsPrev => 'Yzyna';

  @override
  String get vsNext => 'Indiki';

  @override
  String get vsPanel => 'Soraglar we jemler';

  @override
  String vsUnanswered(int n) {
    return 'Jogapsyz ($n)';
  }

  @override
  String vsAnswered(int n) {
    return 'Jogaply ($n)';
  }

  @override
  String get vsNoneLeft => 'Ähli soraga jogap berildi';

  @override
  String get vsNoneAnswered => 'Heniz jogap ýok';

  @override
  String get pickExpandAll => 'Hemmesini aç ýa-da ýap';

  @override
  String get removeConfirmQ => 'Hakykatdan aýyrmak isleýärsiňizmi?';

  @override
  String get removeAction => 'Aýyr';

  @override
  String get lvTitle => 'Duşuşyk';

  @override
  String get lvHint => 'Soragnama boýunça ýerinde jogap: ✗ / ✓, bir-birden';

  @override
  String get lvPickSupplier => 'Haýsy üpjünçi bilen duşuşyk?';

  @override
  String get lvNoSuppliers => 'Ilki liniýa üpjünçi goşuň';

  @override
  String get lvNoForm => 'Soragnamada sorag ýok';

  @override
  String get lvDraftQ =>
      'Soragnamanyň tassyklanan wersiýasy ýok. Jogaplar wersiýa boýunça saklanýar: garalama tassyklanyp başlansynmy?';

  @override
  String get lvDraftNewerQ => 'Soragnamada tassyklanmadyk üýtgeşmeler bar.';

  @override
  String get lvPublishStart => 'Tassykla we başla';

  @override
  String lvUseCurrent(int n) {
    return '$n-nji wersiýa bilen başla';
  }

  @override
  String get lvTransfer => 'Soragnama geçir';

  @override
  String lvTransferQ(String name) {
    return 'Jogaplary $name soragnamasyna geçireýinmi?';
  }

  @override
  String lvBadge(String line) {
    return 'Satyn alyş · $line';
  }

  @override
  String get lvLocked =>
      'Jogaplary geçirip bolmaýar: taslama tamamlandy ýa-da arhiwde, ýa-da üpjünçi liniýadan aýryldy';

  @override
  String get trHintNetwork =>
      'Iki telefonda hem VPN-i öçüriň. Telefonlar bir Wi-Fi-de bolsun ýa-da biri beýlekisiniň hotspotuna birikdirilsin. Myhmanhana ýa-da ofis Wi-Fi-si telefonlary biri-birinden ýapyp biler — şonda hotspot ulanyň. Bluetooth bilen işlemeýär.';

  @override
  String get trTried => 'Synanyşylan salgylar:';

  @override
  String get impMissingVisit => 'Duşuşykda jogapsyz';
}
