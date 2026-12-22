# Canlı arayüz tasarımı

Görsel kaynak: https://claude.ai/artifact/9PR8Upd58fogAgxvX1AZvy

## Amaç

Oyun ve başlangıç ekranını daha canlı ve eğlenceli yapmak. Oyun kuralları, puanlama,
kelime havuzları ve reklam/onay akışı değişmez.

## Arka plan

- İzometrik küp deseni, tek `CustomPainter`; resim dosyası yok.
- Renk `difficultyTier` değerine bağlı (üst / sol / sağ yüz):
  - Kolay, turkuaz: `#86EBE1` `#6FDFD4` `#5DD2C7`
  - Orta, mercan: `#FFC6B0` `#FFB59B` `#FFA78A`
  - Zor, lila: `#D6C5FF` `#C6B1FF` `#B8A0FB`
- Başlangıç ekranı turkuaz deseni kullanır.
- Desen hareketsizdir ve `RepaintBoundary` içindedir.

## Oyun ekranı

- Varsayılan AppBar kalkar. Üst satır: geri, "Cubeword", ses, istatistik, sıfırla.
  Geri düğmesi bugünkü istatistik penceresini açar.
- Beyaz bilgi paneli: tur ve zorluk, skor, combo rozeti (×1 gri, ×2 sarı, ×3 kırmızı).
- Hedef kelime kutuları ortada. Gizli harf `?` görünür; `targetMask` `*` üretmeye devam eder.
- Koyu tepsi (`#1B1A4B`) içinde küp satırı ve kelime satırı.
- Küpler: yuvarlak köşe, kalın alt kenar, basınca çöker. Normal küp renkleri mavi, mor ve pembe.
  Joker altın ve yıldızlı, ipucu açık mavi ve ampullü.
- Dönüş hakkı nokta ile gösterilir; 6'dan fazlaysa rakam. Hak bitince küp grileşir.
- Kelime satırı: doğru yeşil, yanlış yerde **turuncu** (`#FF8A1F`), yok kırmızı.
  Turuncu, joker altınıyla karışmaması içindir. Durum simgeleri korunur.
- Tek ana düğme, duruma göre:
  - normal: "Kelime Gönder"
  - hedef bulundu: "Yeni Tur"
  - tur kilitlendi (`isRoundStuck`): "Turu Pas Geç"
- Altında "Satırı Temizle" ve "Video: +3 dönüş". Hedef bulununca ikisi de gizlenir.
  Reklam hazır değilken video düğmesi bugünkü gibi pasif ve "Reklam Yükleniyor..." yazılıdır.
- Pencereler (istatistik, sıfırlama onayı) aynı font, renk ve köşe yuvarlaklığını alır.

## Hareket

- Hedef bulununca: harfler sırayla zıplar, konfeti bir kez düşer, skor sayarak artar, `+puan` uçar.
- Geçersiz veya eksik gönderimde kelime satırı sallanır.
- Combo ×2 ve üstünde rozet nabız atar.
- Bugünkü çapraz küp dönüşü korunur.
- `MediaQuery.disableAnimations` açıksa hepsi atlanır, son durum doğrudan gösterilir.
- Yalnızca Flutter animasyonları; yeni paket yok.

## Başlangıç ekranı

- "CUBE / WORD" iki satır küp, koyu tepsi içinde. Bugünkü düşme animasyonu korunur.
- "Başla" (Türkçe) sarı ana düğme, "Start" (İngilizce) beyaz düğme.
- Gizlilik ayarları düğmesi gerektiğinde bugünkü gibi görünür.

## Font

Baloo 2 (OFL lisansı), `assets/fonts/` altında lisans dosyasıyla birlikte.

## Kod yapısı

- `lib/widgets/cube_pattern.dart`: desen ve renk takımları.
- `lib/widgets/candy_button.dart`: basınca çöken ortak yüzey; küpler ve düğmeler kullanır.
- `lib/widgets/confetti.dart`: tek seferlik konfeti.
- `GameProvider`: yalnızca arayüzün ihtiyaç duyduğu ekler; son gönderimin sonucu ve
  kazanılan puan, yeni kısa etiketler (`_t(tr, en)` ile).

## Dayanıklılık

- Tasarım 390×844 içindir. Kısa ekranda boşluklar daralır, yetmezse içerik kayar; hiçbir düğme kesilmez.
- Büyük sistem yazı boyutunda ve uzun durum mesajında taşma olmaz.
- Ekran okuyucu etiketleri korunur.

## Test

- Var olan `Key` değerleri korunur. `word-row-text` görünür satırdan kalkar, aynı metin
  kelime satırının ekran okuyucu etiketine taşınır ve `Key` orada durur.
- `widget_test.dart` içindeki `*` beklentisi `?` olur.
- Yeni testler: ana düğmenin üç durumu; 320×568 ve 390×844 boyutlarında taşma olmaması;
  gönderim sonucunun doğru, geçersiz ve eksik kelimede doğru bildirilmesi.
- Değişiklikten önce `flutter test` çalıştırılıp var olan hatalar kaydedilir.

## Kapsam dışı

Günlük kelime, giriş serisi, açılabilir küp temaları, mağaza görselleri.
