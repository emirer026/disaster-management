import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/seasonal_screen.dart';

/// Akıllı deprem çantası: listeyi hanedeki kişilere, profildeki
/// ilaçlara ve evcil hayvanlara, bir de mevsime göre hesaplar.
/// AFAD'ın ilk 72 saat önerisine göre: kişi başı günde 2 litre su, 3 günlük gıda.

class BagItem {
  const BagItem(this.id, this.name, this.detail, {this.perishable = false});

  final String id;
  final String name;
  final String detail;

  /// Son kullanma tarihi takip edilen ürün mü?
  final bool perishable;
}

class BagCategory {
  const BagCategory(this.title, this.icon, this.items, {this.note});

  final String title;
  final IconData icon;
  final List<BagItem> items;
  final String? note;
}

/// Çanta listesini hesaplar.
List<BagCategory> buildBag(AppState s) {
  final h = s.household;
  final people = h.people;
  final season = Season.fromDate(DateTime.now());

  final categories = <BagCategory>[
    BagCategory('Su ve gıda', Icons.water_drop, [
      BagItem('water', 'İçme suyu', '${people * 6} litre: kişi başı günde 2 litre, 3 gün',
          perishable: true),
      BagItem('food', 'Hazır yiyecek',
          '${people * 9} öğünlük konserve, kraker, kuru yemiş', perishable: true),
      const BagItem('opener', 'Konserve açacağı', '1 adet'),
    ]),
    BagCategory(
      'İlk yardım ve sağlık',
      Icons.medical_services,
      [
        const BagItem('first_aid', 'İlk yardım çantası', 'Sargı bezi, flaster, antiseptik, makas',
            perishable: true),
        BagItem('whistle', 'Düdük', '$people adet, enkaz altında sesini duyurmak için'),
        BagItem('mask', 'Toz maskesi', '${people * 2} adet'),
        for (final m in s.medicines)
          BagItem('med_${m.name}', m.name,
              m.dose.isEmpty ? 'En az 7 günlük' : 'En az 7 günlük, ${m.dose}',
              perishable: true),
      ],
      note: s.medicines.isEmpty
          ? 'Profiline ilaç eklersen buraya kendiliğinden gelir.'
          : 'İlaçların profilinden eklendi.',
    ),
    const BagCategory('Belgeler ve para', Icons.description, [
      BagItem('documents', 'Kimlik ve önemli belgelerin fotokopisi', 'Su geçirmez poşet içinde'),
      BagItem('cash', 'Nakit para', 'Kartlar ve bankamatikler çalışmayabilir'),
      BagItem('contacts', 'Acil durum telefon listesi', 'Kâğıda yazılı; telefonun kapanabilir'),
    ]),
    BagCategory('Işık ve iletişim', Icons.flashlight_on, [
      BagItem('flashlight', 'El feneri', '$people adet'),
      const BagItem('batteries', 'Yedek pil', 'Fener ve radyo için', perishable: true),
      const BagItem('radio', 'Pilli radyo', 'Elektrik ve internet kesilince haber almak için'),
      const BagItem('powerbank', 'Dolu powerbank ve kablo', '1 adet, ayda bir şarj et'),
    ]),
    BagCategory('Giyim ve barınma', Icons.checkroom, [
      BagItem('clothes', 'Yedek kıyafet', '$people kişilik, iç çamaşırı ve çorap dahil'),
      BagItem('blanket', 'Battaniye ya da uyku tulumu', '$people adet'),
      const BagItem('shoes', 'Sağlam ayakkabı', 'Kırık cam ve molozlara karşı'),
      const BagItem('gloves', 'İş eldiveni', '1 çift'),
    ]),
    BagCategory('Hijyen', Icons.soap, [
      const BagItem('wipes', 'Islak mendil', '2 paket', perishable: true),
      BagItem('hygiene', 'Diş fırçası, sabun, tuvalet kâğıdı', '$people kişilik'),
      const BagItem('trash_bags', 'Çöp poşeti', '10 adet'),
    ]),
    if (h.babies > 0)
      BagCategory('Bebek', Icons.child_friendly, [
        BagItem('diapers', 'Bebek bezi', '${h.babies * 30} adet'),
        BagItem('formula', 'Mama ve biberon', '${h.babies} bebek için 3 günlük',
            perishable: true),
        const BagItem('baby_blanket', 'Bebek battaniyesi', '1 adet'),
      ]),
    if (h.children > 0)
      BagCategory('Çocuk', Icons.toys, [
        const BagItem('child_photo', 'Çocuğun güncel fotoğrafı',
            'Kaybolursa tanınması için, üstüne telefonunu yaz'),
        const BagItem('toy', 'Küçük oyuncak ya da kitap', 'Sakinleştirmek için'),
      ]),
    if (h.elderly > 0)
      BagCategory('Yaşlı bakımı', Icons.elderly, [
        const BagItem('glasses', 'Yedek gözlük', '1 adet'),
        const BagItem('hearing', 'İşitme cihazı pili', 'Kullanıyorsa', perishable: true),
        const BagItem('cane', 'Baston ya da yürüteç', 'Kullanıyorsa'),
      ]),
    if (s.pets.isNotEmpty)
      BagCategory(
        'Evcil hayvan',
        Icons.pets,
        [
          BagItem('pet_food', 'Mama ve su kabı', '${s.pets.length} hayvan için 3 günlük',
              perishable: true),
          const BagItem('pet_leash', 'Tasma ve taşıma çantası', 'Toplanma alanına götürmek için'),
          const BagItem('pet_card', 'Aşı karnesi fotokopisi', '1 adet'),
        ],
        note: 'Evcil hayvanların profilinden eklendi: '
            '${s.pets.map((p) => p.name).join(', ')}.',
      ),
    BagCategory('${season.label} için ek', season.icon, switch (season) {
      Season.winter => [
          BagItem('thermal', 'Termal battaniye', '$people adet'),
          const BagItem('hand_warmer', 'El ısıtıcı', '1 paket', perishable: true),
          BagItem('hat', 'Bere ve eldiven', '$people kişilik'),
        ],
      Season.summer => [
          BagItem('extra_water', 'Ekstra su', '$people litre daha', perishable: true),
          const BagItem('sun', 'Şapka ve güneş kremi', '1 adet', perishable: true),
        ],
      Season.autumn || Season.spring => [
          BagItem('raincoat', 'Yağmurluk', '$people adet'),
          const BagItem('dry_bag', 'Su geçirmez poşet', 'Belgeler ve telefon için'),
        ],
    }),
  ];
  return categories;
}

// ---------------------------------------------------------------------------
// Son kullanma tarihi
// ---------------------------------------------------------------------------

enum ExpiryState { none, ok, soon, expired }

/// Bugünden tarihe kaç gün var (geçtiyse eksi).
int daysUntil(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(date.year, date.month, date.day);
  return day.difference(today).inDays;
}

/// 30 gün ya da daha az kaldıysa "yaklaşıyor" sayılır.
ExpiryState expiryStateOf(DateTime? date) {
  if (date == null) return ExpiryState.none;
  final days = daysUntil(date);
  if (days < 0) return ExpiryState.expired;
  if (days <= 30) return ExpiryState.soon;
  return ExpiryState.ok;
}

/// Tarihi "12.05.2027" biçiminde yazar.
String formatDate(DateTime d) {
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day.$month.${d.year}';
}

// ---------------------------------------------------------------------------
// İlerleme
// ---------------------------------------------------------------------------

class BagProgress {
  const BagProgress({
    required this.packed,
    required this.total,
    required this.expiringSoon,
    required this.expired,
  });

  final int packed;
  final int total;
  final int expiringSoon;
  final int expired;

  double get ratio => total == 0 ? 0 : packed / total;
  int get percent => (ratio * 100).round();
  bool get complete => total > 0 && packed == total;
}

BagProgress bagProgress(AppState s) {
  var packed = 0;
  var total = 0;
  var soon = 0;
  var expired = 0;
  for (final category in buildBag(s)) {
    for (final item in category.items) {
      total++;
      if (s.bagPacked.contains(item.id)) packed++;
      final state = expiryStateOf(s.bagExpiry[item.id]);
      if (state == ExpiryState.soon) soon++;
      if (state == ExpiryState.expired) expired++;
    }
  }
  return BagProgress(packed: packed, total: total, expiringSoon: soon, expired: expired);
}

// ---------------------------------------------------------------------------
// Bildirimler
// ---------------------------------------------------------------------------

/// Son kullanma tarihi geçmiş ya da 30 gün içinde dolacak ürün.
class ExpiryAlert {
  const ExpiryAlert(this.item, this.date);

  final BagItem item;
  final DateTime date;

  int get daysLeft => daysUntil(date);
  bool get expired => daysLeft < 0;

  String get message {
    if (expired) return '${item.name}: son kullanma tarihi geçti';
    if (daysLeft == 0) return '${item.name}: son kullanma tarihi bugün';
    return '${item.name}: son kullanma tarihine $daysLeft gün kaldı';
  }
}

/// Bildirim gösterilecek ürünler; en acil olan en üstte.
List<ExpiryAlert> expiryAlerts(AppState s) {
  final alerts = <ExpiryAlert>[];
  for (final category in buildBag(s)) {
    for (final item in category.items) {
      final date = s.bagExpiry[item.id];
      final state = expiryStateOf(date);
      if (date != null && (state == ExpiryState.soon || state == ExpiryState.expired)) {
        alerts.add(ExpiryAlert(item, date));
      }
    }
  }
  alerts.sort((a, b) => a.date.compareTo(b.date));
  return alerts;
}
