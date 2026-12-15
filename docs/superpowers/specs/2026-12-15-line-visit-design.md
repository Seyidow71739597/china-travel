# Liniýa duşuşygy, katlanýan sorag saýlaýjy, aýyrmak tassyklamasy — dizaýn

Sene: 2026-12-15. Ulanyjy bilen ylalaşylan (söhbetdeşlikde A1, B2, C «hökmany»; «yeni sürüm olarak derleyebilirsin»).

## Niýet
Satyn alyşda zawoda baranda liniýanyň soragnamasyny ýerinde, Soraglar → Duşuşyklardaky ýaly
(bir sorag, ✗/✓, çep panel) jogaplamak we jogaplary üpjünçiniň soragnamasyna geçirmek.
Uzyn sanawlarda çalt hereket, gözleg we tötänleýin aýyrmaga garşy tassyklama.

## 1. Liniýa duşuşygy
- Liniýa ekranynda täze «Duşuşyk» kartoçkasy: üpjünçi saýlanýar (liniýanyň dalaşgärleri), duşuşyk başlaýar.
- Duşuşyk **tassyklanan wersiýa** bilen başlaýar. Diňe garalama bar bolsa Word akymyndaky ýaly soralýar:
  «Garalamany tassykla we başla» ýa-da (wersiýa bar bolsa) «vN bilen başla». Wersiýa-da, garalama-da ýok bolsa başlamaýar.
- Soraglar: wersiýanyň soraglary, soňra şol üpjünçiniň goşmaça soraglary. Ölçegler (✗/✓) kitaphanadaky
  şablondan (`sourceId`) alynýar; şablon pozulan bolsa ölçegsiz.
- Duşuşyk Soraglaryň duşuşyk ulgamynda saklanýar (`qa_v1`, ikinji ulgam ýok). `Visit` goşmaça baglanyşyk saklaýar:
  `proc = {lineId, supplierId, versionNo}`; `VisitQuestion.formQuestionId` — soragnamadaky soragyň id-si.
  `QaController` satyn alyşy bilmeýär, diňe id saklaýar. Ady: «Üpjünçi — Liniýa».
- Duşuşyk ekrany üýtgemeýär (Indiki/Yzyna, çep panel, ✗/✓). Soraglar → Duşuşyklar sanawynda hem görünýär,
  ýanynda «Satyn alyş · Liniýa» nyşany.
- Liniýa ekranynda her duşuşyk: üpjünçi, «9/24 · ✓5 ✗2», basylsa açylýar.

## 2. Jogaplary soragnama geçirmek (B2)
- «Tamamla» basylanda baglanyşykly duşuşykda soralýar: «Jogaplary … soragnamasyna geçireýinmi?».
  Duşuşygyň menýusynda hem «Soragnama geçir» elmydama bar.
- Word importynyň barlag ekrany (`AnswerReviewScreen`) ulanylýar: täze jogap goşulýar, tapawutly jogapda
  köne goralýar we ulanyjy saýlaýar, deň bolsa geçilmeýär. Faýl ýok (Kitaphana resminama goşulmaýar).
- Geçýän: baha, «Degişli däl», bellik, ✓/✗. Suratlar/wideolar duşuşykda galýar.
- Taslama gulplanan bolsa geçirilmeýär, sebäbi habar berilýär.
- Soragnamada elde ýazmak öňküsi ýaly işleýär.

## 3. Sorag saýlaýjy (bir ekran)
- Satyn alyşyň öz saýlaýjysy aýrylýar; ikisi hem `showQuestionPicker` ulanýar.
- Toparlar katlanýar (`>`/`˅`); birden köp topar bolsa ýapyk başlaýar. Topar setirinde saýlanan sany.
- Göni gözleg (her harpda): harp tapawudy hasaba alynmaýar (o=ö, s=ş, c=ç, u=ü, a=ä, n=ň, y=ý, z=ž, е=ё).
  Gözleg wagtynda gabat gelen toparlar açyk. «Hemmesini aç / ýap».
- Eýýäm goşulan soraglar (soragnamada) görkezilýär, saýlanmaýar. «Täze sorag» düwmesi satyn alyşda galýar.

## 4. Aýlanma zolagy (scrollbar)
- Bütin programmada dik sanawlarda tutup süýşürilýän zolak (bir `ScrollBehavior`).

## 5. «…» menýu we bulanyk tassyklama
- Soragnamadaky sorag: ✱ we ✕ ýerine «…»: «✱ Hökmany» (açmak/ýapmak), «✕ Aýyr».
- Aýyrmak/pozmak hemişe tassyklanýar: arkasy bulanyk, sorag ady, «Hakykatdan aýyrmak isleýärsiňizmi?», «Hawa / Ýok».
- Öň tassyklamasyz aýyrýan ýerler tassyklama alýar: soragnama soragy, goşmaça sorag, ýerden sorag aýyrmak,
  firma logosy. Sanawdaky ✕ düwmeleri (dalaşgär üpjünçi, goşmaça sorag) «…» menýu bolýar.
- Öň tassyklaýan ýerler täze bulanyk penjirä geçýär (bir görnüş).
- Gözlegi arassalaýan we kartoçkany ýapýan ✕-ler aýyrmak däl — üýtgemeýär.

## Çemeleşmeler
- Duşuşyk: (A) Soraglaryň duşuşygyny baglanyşyk bilen ulanmak — saýlandy, ikinji ulgam ýok;
  (B) satyn alyşa aýry duşuşyk modeli — iki ulgam, CLAUDE.md garşy.
- Geçirmek: (A) barlag ekrany arkaly — saýlandy, el bilen ýazylan jogap ýitmeýär; (B) awtomatik üstüne ýazmak — ret edildi.
- Wersiýa: garalama bilen başlamak ret edildi — jogaplar wersiýa bagly saklanýar.

## Gurujyna galdyrylan
Düwme/açar atlary, menýu ikonlary, aýlanma zolagynyň galyňlygy, nyşanyň reňki.
