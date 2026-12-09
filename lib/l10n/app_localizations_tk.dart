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
  String get mapNormal => 'Normal';

  @override
  String get mapSatellite => 'Hemra';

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
  String get warnNoApiKey => 'Google açary ýok: wagtlar çak bilen';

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
  String get errInvalidKey => 'Google açary dogry däl';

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
}
