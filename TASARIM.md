# Hazır – Tasarım sistemi

Kaynak: `lib/theme.dart`. Yeni ekran yazarken buradaki değerleri kullan, sabit sayı yazma.

## Yön
Açık ve sakin: hafif gri zemin, beyaz kartlar, ince çizgiler, gölge yok.
Renkler yumuşak ve yalnızca anlam taşır. Simgeler rengin yumuşak tonu üstünde durur.
Tek dolu renkli düğme her ekranda en önemli eylemdir (ör. ACİL DURUM, Binadan çıktım).

## Renk (AppColors)
| Rol | Token | Not |
|---|---|---|
| Zemin / kart / ikincil yüzey | background (açık gri), surface (beyaz), surfaceHigh | |
| Yumuşak ton | AppColors.soft(renk) | Simge kutuları, seçili sekme |
| Yazı 4 seviye | text, textSecondary, muted, faint | faint sadece ipucu/pasif |
| Çizgi | hairline, border, borderStrong | Şeffaf beyaz |
| Hazırlık / ana eylem | primary (sakin mavi) | Önce bölümü |
| Acil | emergency | Anında bölümü, ACİL DURUM düğmesi |
| Güvende | safe (çıkış yeşili) | Sonra bölümü, "Binadan çıktım" |

Renkli zemin üstündeki yazı/simge için `onColor(renk)` kullan (sarıda koyu, diğerlerinde beyaz).

## Ölçüler
- Boşluk (AppSpace): 4, 8, 12, 16, 24, 32. Başka değer yok.
- Köşe (AppRadius): sm 6 (etiket), md 10 (düğme, simge kutusu, yazı kutusu), lg 16 (kart, alttan pencere).
- Yazı (Barlow): 12 etiket, 14 ikincil, 16 gövde, 18 alt başlık, 20–24 ekran başlığı, 28+ çok nadir.
- Dokunma alanı en az 48×48.
- Derinlik: gölge yok; ayrım ince kenar çizgisiyle.

## Ortak parçalar
- `SignCard`: sade beyaz kart.
- `SignIcon(ikon, color: renk)`: yumuşak zeminli simge kutusu.
- `Panel`, `SectionTitle`, `NoteText`, `Tag`, `BulletLine`: `widgets.dart`.

## Kontrast
Normal yazı en az 4.5:1, büyük yazı ve simge en az 3:1. Sarı (warning) zemine beyaz yazma.
