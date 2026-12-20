import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'hz_data.dart';
import 'hz_geo.dart';
import 'hz_style.dart';

// Harita, koridor ve eşleştirme veri modelleri.
//
// Firestore:
//   hazards/{id}     olay bildirimleri (yol kapalı, enkaz, gaz kaçağı...)
//   places/{id}      toplanma alanı, dağıtım noktası, depo (yetkili ekler)
//   corridors/{id}   erişilebilir ulaşım koridorları (yetkili ekler)
//   vehicles/{id}    gönüllülerin sağladığı lojistik araçları
//   transports/{id}  tahliye / nakil talepleri
//   config/app       afet başlangıcı ve rota servisi anahtarı

// ============================================================================
// OLAY TÜRLERİ
// ============================================================================

class IncidentType {
  const IncidentType(this.key, this.label, this.icon, this.color, this.bg, this.radius,
      {this.blocksRoad = false, this.hint = ''});

  final String key;
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;

  /// Rotada kaçınma yarıçapı (metre). 0: kaçınılmaz.
  final double radius;

  /// Yolu geçilmez yapar ("yol açık" bildirimi bunu kaldırır).
  final bool blocksRoad;
  final String hint;

  bool get isOpenRoad => key == 'yol_acik';
}

const List<IncidentType> incidentTypes = [
  IncidentType('yol_kapali', 'Yol kapalı', Lu.ban, C.rose600, C.rose50, 25,
      blocksRoad: true, hint: 'Araç ve yaya geçemiyor'),
  IncidentType('hasarli_yol', 'Hasarlı yol / çökme', Lu.construction, C.rose600, C.rose50, 30,
      blocksRoad: true, hint: 'Yolda çatlak, çökme, kopmuş asfalt'),
  IncidentType('enkaz', 'Bina yıkıldı / enkaz', Lu.building2, C.rose700, C.rose100, 45,
      blocksRoad: true, hint: 'Yıkılan bina, yola taşan enkaz'),
  IncidentType('gaz', 'Gaz kaçağı', Lu.wind, C.orange600, C.orange50, 90, hint: 'Doğalgaz kokusu, sızıntı'),
  IncidentType('yangin', 'Yangın', Lu.flame, C.orange600, C.orange50, 90, hint: 'Duman, alev'),
  IncidentType('su', 'Su baskını', Lu.waves, C.sky600, C.sky50, 60, blocksRoad: true, hint: 'Yolu su basmış'),
  IncidentType('elektrik', 'Kopuk elektrik hattı', Lu.zap, C.amber600, C.amber50, 35,
      hint: 'Yere düşmüş kablo, direk'),
  IncidentType('hasarli', 'Hasarlı / riskli bina', Lu.building, C.amber700, C.amber100, 30,
      hint: 'Çatlak, eğilmiş bina'),
  IncidentType('yol_acik', 'Yol açık', Lu.checkCircle2, C.emerald600, C.emerald50, 0,
      hint: 'Daha önce kapalı olan yol açıldı'),
  IncidentType('diger', 'Diğer tehlike', Lu.alertTriangle, C.stone700, C.stone100, 20),
];

IncidentType incidentType(String key) =>
    incidentTypes.firstWhere((t) => t.key == key, orElse: () => _legacyType(key));

/// Eski bildirimlerde tür yoktu; başlıktan tahmin edilir.
IncidentType _legacyType(String title) {
  final t = title.toLowerCase();
  IncidentType byKey(String k) => incidentTypes.firstWhere((x) => x.key == k);
  if (t.contains('gaz')) return byKey('gaz');
  if (t.contains('elektrik') || t.contains('tel')) return byKey('elektrik');
  if (t.contains('çök') || t.contains('hasarlı yol')) return byKey('hasarli_yol');
  if (t.contains('bina')) return byKey('hasarli');
  if (t.contains('yol')) return byKey('yol_kapali');
  return byKey('diger');
}

const List<String> incidentStatuses = ['Doğrulanmadı', 'Doğrulandı', 'Çözüldü'];

class Incident {
  Incident({
    required this.id,
    required this.type,
    required this.title,
    required this.point,
    required this.address,
    required this.note,
    required this.person,
    required this.uid,
    required this.status,
    required this.confirmedBy,
    required this.at,
  });

  final String id;
  final IncidentType type;
  final String title;

  /// Eski bildirimlerde konum yok (null).
  final LatLng? point;
  final String address;
  final String note;
  final String person;
  final String uid;

  /// 0 doğrulanmadı, 1 doğrulandı, 2 çözüldü.
  final int status;
  final List<String> confirmedBy;
  final DateTime at;

  bool get active => status < 2;
  String get place => address.isNotEmpty ? address : (point == null ? 'Konum yok' : coordText(point!));
}

/// Aynı yerden (50 m içinde) gelen "bina yıkıldı" bildirimleri.
class CollapseCluster {
  CollapseCluster(this.first);

  /// En eski bildirim (kimlik olarak kullanılır).
  final Incident first;
  final List<Incident> incidents = [];
  final Set<String> reporters = {};
  double _lat = 0;
  double _lng = 0;

  String get id => first.id;
  LatLng get center => LatLng(_lat, _lng);

  /// Farklı kişi sayısı (bildiren + "ben de gördüm" diyen).
  int get count => reporters.length;

  void add(Incident i) {
    incidents.add(i);
    if (i.uid.isNotEmpty) reporters.add(i.uid);
    reporters.addAll(i.confirmedBy);
    final n = incidents.length;
    _lat = (_lat * (n - 1) + i.point!.latitude) / n;
    _lng = (_lng * (n - 1) + i.point!.longitude) / n;
  }

  bool get approved => incidents.any((i) => i.status == 1);
  bool get rejected => incidents.every((i) => i.status == 2);

  String get address {
    for (final i in incidents) {
      if (i.address.isNotEmpty) return i.address;
    }
    return coordText(center);
  }

  DateTime get lastAt => incidents.map((i) => i.at).reduce((a, b) => a.isAfter(b) ? a : b);
  List<String> get notes => [for (final i in incidents) if (i.note.isNotEmpty) i.note];
}

// ============================================================================
// YERLER, KORİDORLAR, ARAÇLAR, NAKİL TALEPLERİ
// ============================================================================

class PlaceKind {
  const PlaceKind(this.key, this.label, this.icon, this.color, this.bg);

  final String key;
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
}

const List<PlaceKind> placeKinds = [
  PlaceKind('toplanma', 'Toplanma alanı', Lu.users, C.emerald600, C.emerald50),
  PlaceKind('dagitim', 'Dağıtım noktası', Lu.package, C.sky600, C.sky50),
  PlaceKind('depo', 'Kaynak deposu', Lu.home, C.indigo600, C.indigo50),
  PlaceKind('saglik', 'Sağlık noktası', Lu.cross, C.rose600, C.rose50),
];

PlaceKind placeKind(String key) => placeKinds.firstWhere((k) => k.key == key, orElse: () => placeKinds.first);

/// Yetkilinin eklediği toplanma alanı / dağıtım noktası / depo.
class AidPlace {
  AidPlace({
    required this.id,
    required this.kind,
    required this.name,
    required this.point,
    required this.address,
    required this.people,
    required this.vulnerable,
    required this.note,
  });

  final String id;
  final PlaceKind kind;
  final String name;
  final LatLng point;
  final String address;

  /// Alandaki yaklaşık kişi sayısı.
  final int people;

  /// Engelli, yaşlı ya da kronik hasta sayısı.
  final int vulnerable;
  final String note;
}

const List<String> corridorStatuses = ['Açık', 'Kısıtlı', 'Kapalı'];

/// Erişilebilir ulaşım / tahliye koridoru.
class Corridor {
  Corridor({
    required this.id,
    required this.name,
    required this.fromName,
    required this.toName,
    required this.points,
    required this.status,
    required this.accessible,
    required this.note,
    required this.distance,
    required this.at,
  });

  final String id;
  final String name;
  final String fromName;
  final String toName;
  final List<LatLng> points;

  /// 0 açık, 1 kısıtlı, 2 kapalı.
  final int status;

  /// Engelli rampası / alçak tabanlı araç uygun.
  final bool accessible;
  final String note;
  final double distance;
  final DateTime at;
}

const List<String> vehicleTypes = ['Minibüs', 'Alçak tabanlı minibüs', 'Pikap', 'Kamyonet', 'Otomobil', 'Ambulans'];
const List<String> vehicleStatuses = ['Hazır', 'Görevde', 'Pasif'];

class Vehicle {
  Vehicle({
    required this.id,
    required this.uid,
    required this.ownerName,
    required this.phone,
    required this.type,
    required this.capacity,
    required this.accessible,
    required this.point,
    required this.status,
    required this.corridorId,
    required this.note,
  });

  final String id;
  final String uid;
  final String ownerName;
  final String phone;
  final String type;
  final int capacity;
  final bool accessible;
  final LatLng? point;

  /// 0 hazır, 1 görevde, 2 pasif.
  final int status;
  final String corridorId;
  final String note;
}

const List<String> transportStatuses = ['Bekliyor', 'Araç yolda', 'Tamamlandı', 'İptal'];

class TransportRequest {
  TransportRequest({
    required this.id,
    required this.uid,
    required this.person,
    required this.phone,
    required this.from,
    required this.fromName,
    required this.toName,
    required this.to,
    required this.people,
    required this.wheelchair,
    required this.note,
    required this.status,
    required this.vehicleId,
    required this.driverUid,
    required this.driverName,
    required this.driverPhone,
    required this.corridorId,
    required this.at,
  });

  final String id;
  final String uid;
  final String person;
  final String phone;
  final LatLng? from;
  final String fromName;
  final String toName;
  final LatLng? to;
  final int people;

  /// Tekerlekli sandalye kullanan kişi sayısı.
  final int wheelchair;
  final String note;

  /// 0 bekliyor, 1 araç yolda, 2 tamamlandı, 3 iptal.
  final int status;
  final String vehicleId;
  final String driverUid;
  final String driverName;
  final String driverPhone;
  final String corridorId;
  final DateTime at;

  bool get open => status < 2;
}

// ============================================================================
// ÖNCELİK SKORU
// ============================================================================

/// İhtiyaç türünün temel puanı (hayati olan yüksek).
const Map<String, int> needWeights = {
  'İlaç': 40,
  'Bebek maması': 32,
  'Su': 30,
  'Gıda paketi': 25,
  'Battaniye': 22,
  'Çadır': 22,
  'Isıtıcı': 20,
  'Bebek bezi': 18,
  'Hijyen paketi': 12,
  'Giysi': 10,
};

class PriorityScore {
  const PriorityScore(this.value, this.need, this.peoplePart, this.vulnerablePart, this.waitPart);

  final int value;
  final int need;
  final int peoplePart;
  final int vulnerablePart;
  final int waitPart;

  String get label => value >= 85
      ? 'Çok yüksek'
      : value >= 70
          ? 'Yüksek'
          : value >= 50
              ? 'Orta'
              : 'Düşük';

  Color get color => value >= 85
      ? C.rose600
      : value >= 70
          ? C.orange600
          : value >= 50
              ? C.amber600
              : C.emerald600;

  String get explain =>
      'İhtiyaç türü $need + kişi sayısı $peoplePart + hassas grup $vulnerablePart + bekleme $waitPart';
}

/// Skor = ihtiyaç türü (en fazla 40) + kişi sayısı (en fazla 25)
///      + engelli/yaşlı/hasta (10) + bekleme süresi (saat başı 5, en fazla 25).
PriorityScore priorityOf(SupplyRequest r, {DateTime? now}) {
  var need = 10;
  for (final k in r.counts.keys) {
    need = max(need, needWeights[k] ?? 10);
  }
  final people = r.people <= 0 ? 1 : r.people;
  final peoplePart = min(25, (people * 25 / 300).ceil());
  final vulnerablePart = r.vulnerable ? 10 : 0;
  final hours = (now ?? DateTime.now()).difference(r.at).inMinutes / 60;
  final waitPart = r.statusIndex >= 2 ? 0 : min(25, (hours * 5).floor());
  final int wait = max(0, waitPart).toInt();
  final int value = min(100, need + peoplePart + vulnerablePart + wait).toInt();
  return PriorityScore(value, need, peoplePart.toInt(), vulnerablePart, wait);
}

/// İhtiyaca göre uygun gönüllü becerisi.
List<String> skillsFor(SupplyRequest r) {
  final keys = r.counts.keys.toSet();
  return [
    if (keys.contains('İlaç') || r.vulnerable) ...['İlk yardım', 'Sağlık', 'Hemşirelik', 'Doktor'],
    if (keys.contains('Çadır')) 'Barınma',
    'Lojistik',
    'Şoför',
  ];
}

/// Kategori süzgeci (Kaynak-İhtiyaç haritası).
const List<String> needCategories = ['Tümü', 'İlaç & Sağlık', 'Su & Gıda', 'Çadır & Barınma', 'Erişilebilir ulaşım'];

bool requestInCategory(SupplyRequest r, String cat) {
  final k = r.counts.keys.toSet();
  return switch (cat) {
    'İlaç & Sağlık' => k.contains('İlaç') || k.contains('Hijyen paketi'),
    'Su & Gıda' => k.contains('Su') || k.contains('Gıda paketi') || k.contains('Bebek maması'),
    'Çadır & Barınma' => k.contains('Çadır') || k.contains('Battaniye') || k.contains('Isıtıcı') || k.contains('Giysi'),
    'Erişilebilir ulaşım' => false,
    _ => true,
  };
}
