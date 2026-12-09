# Uygulama içi güncelleme — kısa tasarım

## Amaç
APK elle dağıtılıyor (1–3 kişi). Yeni sürüm çıkınca kullanıcı Ayarlar'dan kontrol eder,
neyin eklendiğini kısaca görür ve isterse oradan günceller.

## Yaklaşımlar
- **Tarayıcıyla indirme:** buton APK bağlantısını açar; indirip kurmak kullanıcıya kalır.
  Basit, izin yok; ama fazladan adım.
- **Uygulama içinde indirme (seçilen):** ilerleme uygulamada görünür, bitince Android
  kurulum ekranı kendiliğinden açılır. İlk seferde «bu uygulamadan kurulum» izni sorulur.
  Kullanıcı «oradan güncelleyebilsin» istedi.

## Kararlar (kullanıcı)
- Sürümler ayrı, **açık** depoda: `Seyidow71739597/china-travel-releases`. Kod orada yok.
- Kontrol yalnızca Ayarlar'da, butonla. Otomatik/arka plan kontrol ve bildirim yok.
- Güncelleme isteğe bağlı: «Ýükle»ye basmazsa hiçbir şey olmaz.
- İlk dağıtım 1.0.0.

## Tasarım
- GitHub `GET /repos/Seyidow71739597/china-travel-releases/releases/latest` (token yok):
  `tag_name` (`v1.0.1`), `body` (notlar), `.apk` uzantılı ilk asset'in `browser_download_url`.
- Sürüm karşılaştırma: `1.2.3` sayısal; etiket başındaki `v` atılır. Uygulamanın sürümü
  `package_info_plus` ile okunur.
- Not biçimi (sürüm açıklaması):
  ```
  ## tk
  - ...
  ## ru
  - ...
  ```
  Seçili dilin bölümü gösterilir; bölüm yoksa tüm metin.
- Servis kod döndürür: `UpdateStatus { upToDate, available, error }` + `UpdateInfo`.
  Çeviri `labels.dart`'ta; ekran yalnızca `AppController` ile konuşur.
- İndirme + kurulum: `ota_update` (Android). Web'de «Ýükle» APK bağlantısını açar.
- Ayarlar: «Täzelenmäni barla» + şu anki sürüm; sonuç: «Siz iň täze wersiýada» ya da kart
  (sürüm, notlar, «Ýükle», indirme yüzdesi). Bağlantı yoksa hata metni.

## İmza
Kalıcı release anahtarı (`android/app/upload-keystore.jks`, `android/key.properties`);
ikisi de git dışında. Kullanıcı yedekler. Anahtar yoksa derleme debug anahtarına düşer.

## Yayın
`flutter build apk --release --dart-define-from-file=keys.json` →
`gh release create v1.0.0 app-release.apk --notes-file ...` (açık depoda).
