import 'package:flutter/material.dart';

import 'theme.dart';

/// Uygulamanın üç bölümü.
enum Phase {
  before('Önce'),
  during('Anında'),
  after('Sonra');

  const Phase(this.label);
  final String label;
}

/// Desteklenen afet türleri.
enum Disaster {
  earthquake('Deprem', Icons.vibration),
  flood('Sel', Icons.water_drop),
  fire('Yangın', Icons.local_fire_department);

  const Disaster(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Ana ekrandaki bir modül kartı.
class AppModule {
  const AppModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.phases,
    required this.disasters,
    required this.builder,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Set<Phase> phases;
  final Set<Disaster> disasters;
  final WidgetBuilder builder;
}

// ---------------- Profil ----------------

class Pet {
  Pet({required this.name, required this.kind, this.note = ''});
  final String name;
  final String kind;
  final String note;
}

class Medicine {
  Medicine({required this.name, this.dose = '', this.note = ''});
  final String name;
  final String dose;
  final String note;
}

// ---------------- İhtiyaç ve destek ----------------

enum NeedStatus {
  received('Talep alındı', Icons.inbox),
  onTheWay('Yola çıktı', Icons.local_shipping),
  delivered('Teslim edildi', Icons.check_circle_outline),
  resolved('İhtiyaç giderildi', Icons.check_circle);

  const NeedStatus(this.label, this.icon);
  final String label;
  final IconData icon;
}

class NeedRequest {
  NeedRequest({
    required this.id,
    required this.item,
    required this.quantity,
    this.note = '',
    required this.createdAt,
    this.status = NeedStatus.received,
  });

  final int id;
  final String item;
  final int quantity;
  final String note;
  final DateTime createdAt;
  NeedStatus status;
}

// ---------------- İkincil tehlikeler ----------------

enum HazardType {
  roadCollapse('Yol çöktü', Icons.block, AppColors.emergency),
  gasLeak('Gaz kaçağı', Icons.warning_amber_rounded, AppColors.warning),
  powerLine('Kopan elektrik teli', Icons.bolt, AppColors.warning),
  damagedBuilding('Hasarlı bina', Icons.apartment, AppColors.emergency),
  flooding('Su birikintisi', Icons.water_drop, AppColors.info);

  const HazardType(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

class HazardMarker {
  HazardMarker({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    required this.createdAt,
    this.confirmations = 1,
  });

  final int id;
  final HazardType type;

  /// Haritadaki konum, 0 ile 1 arasında (genişlik ve yüksekliğe oranla).
  final double x;
  final double y;
  final DateTime createdAt;
  int confirmations;
}

// ---------------- Sel bildirimi ----------------

enum WaterLevel {
  ankle('Ayak bileği'),
  knee('Diz'),
  waist('Bel'),
  impassable('Araç geçemez');

  const WaterLevel(this.label);
  final String label;
}

class FloodReport {
  FloodReport({
    required this.level,
    required this.rising,
    this.note = '',
    required this.createdAt,
  });

  final WaterLevel level;
  final bool rising;
  final String note;
  final DateTime createdAt;
}

// ---------------- Triaj ----------------

enum TriageLevel {
  red('Kırmızı: hemen müdahale', AppColors.emergency),
  yellow('Sarı: bekleyebilir, izlenmeli', AppColors.warning),
  green('Yeşil: hafif yaralı', AppColors.safe),
  critical('Nefes yok: hemen 112', AppColors.text);

  const TriageLevel(this.label, this.color);
  final String label;
  final Color color;
}

class TriageResult {
  TriageResult({required this.level, required this.createdAt, this.note = ''});
  final TriageLevel level;
  final DateTime createdAt;
  final String note;
}

/// Saati "14.05" biçiminde yazar.
String formatClock(DateTime time) {
  final h = time.hour.toString().padLeft(2, '0');
  final m = time.minute.toString().padLeft(2, '0');
  return '$h.$m';
}

// ---------------- Aile ----------------

/// Bir aile üyesinin durumu. Kendisi ya da yetki verdiği bir aile üyesi bildirir.
enum FamilyStatus {
  unknown('Durum bilinmiyor', Icons.help_outline, AppColors.muted),
  safe('Güvende', Icons.check_circle, AppColors.safe),
  noPhone('Telefonu yanında değil', Icons.phone_disabled, AppColors.warning),
  needsHelp('Yardım gerekiyor', Icons.warning_amber_rounded, AppColors.emergency);

  const FamilyStatus(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

/// Aile üyesi adına verilen karar: ne yapacak, nereye gidecek.
enum FamilyPlan {
  none('Henüz karar yok'),
  stayHome('Evde kalıyor'),
  goToGathering('Toplanma alanına gidiyor'),
  goToRelative('Akrabaya gidiyor'),
  needsPickup('Alınması gerekiyor');

  const FamilyPlan(this.label);
  final String label;
}

class FamilyMember {
  FamilyMember({
    required this.id,
    required this.name,
    required this.relation,
    this.phone = '',
    this.verified = false,
    this.status = FamilyStatus.unknown,
    this.plan = FamilyPlan.none,
    this.note = '',
    this.updatedBy,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String relation;

  /// Boşsa kişinin telefonu yok (örneğin küçük çocuk ya da yaşlı).
  final String phone;

  /// Telefon numarası doğrulama koduyla onaylandı mı?
  final bool verified;

  bool get hasPhone => phone.isNotEmpty;

  FamilyStatus status;
  FamilyPlan plan;
  String note;
  String? updatedBy;
  DateTime? updatedAt;
}

/// Telefon numarası geçerli mi? Boşluk, tire gibi işaretler yok sayılır.
bool isValidPhone(String text) {
  final digits = text.replaceAll(RegExp(r'\D'), '');
  return digits.length >= 10 && digits.length <= 12;
}

// ---------------- Deprem çantası ----------------

/// Hanede yaşayanlar. Deprem çantası listesi buna göre hesaplanır.
class Household {
  int adults = 1;
  int children = 0;
  int babies = 0;
  int elderly = 0;

  int get people => adults + children + babies + elderly;
}
