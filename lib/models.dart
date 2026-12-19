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
  Pet({required this.name, required this.kind, this.note = '', this.serverId});
  final String name;

  /// Veritabanındaki kimliği (silmek için). Sunucuya kaydedilmediyse null.
  int? serverId;
  final String kind;
  final String note;
}

class Medicine {
  Medicine({required this.name, this.dose = '', this.note = '', this.serverId});
  final String name;

  /// Veritabanındaki kimliği (silmek için). Sunucuya kaydedilmediyse null.
  int? serverId;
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
    this.urgent = false,
    this.deliverTo = '',
    this.status = NeedStatus.received,
  }) : statusTimes = {NeedStatus.received: createdAt};

  /// Sunucuya kaydedilince veritabanı kimliğiyle değişir.
  int id;
  final String item;
  final int quantity;
  final String note;
  final DateTime createdAt;

  /// Acil talep mi? (lojistikte önce ele alınır)
  final bool urgent;

  /// Teslim yeri: ev adresi, bulunduğum yer ya da toplanma alanı.
  final String deliverTo;
  NeedStatus status;

  /// Her durumun gerçekleştiği saat.
  final Map<NeedStatus, DateTime> statusTimes;
}

// ---------------- İkincil tehlikeler ----------------

enum HazardType {
  roadCollapse('Yol çöktü', Icons.block, AppColors.emergency,
      'Araçla ya da yürüyerek geçme, etrafından dolaş.'),
  damagedBuilding('Hasarlı bina', Icons.apartment, AppColors.emergency,
      'İçine girme, yanından geçme; artçıda yıkılabilir.'),
  gasLeak('Gaz kaçağı', Icons.warning_amber_rounded, AppColors.warning,
      'Kıvılcım çıkaracak şeyleri kullanma, uzaklaş. Doğalgaz acil: 187.'),
  powerLine('Kopan elektrik teli', Icons.bolt, AppColors.warning,
      'En az 10 metre uzak dur, dokunma. Elektrik arıza: 186.'),
  fire('Yangın', Icons.local_fire_department, AppColors.emergency,
      'Uzaklaş, rüzgârı arkana al. İtfaiye: 112.'),
  flooding('Su birikintisi', Icons.water_drop, AppColors.info,
      'Yürüyerek ya da araçla girme; derinliği belli değil.');

  const HazardType(this.label, this.icon, this.color, this.advice);
  final String label;
  final IconData icon;
  final Color color;

  /// Bu tehlikenin yakınındakilere kısa öneri.
  final String advice;
}

class HazardMarker {
  HazardMarker({
    required this.id,
    required this.type,
    required this.lat,
    required this.lng,
    required this.createdAt,
    this.note = '',
    this.confirmations = 1,
    this.confirmedByMe = false,
  });

  /// Sunucuya kaydedilince veritabanı kimliğiyle değişir.
  int id;
  final HazardType type;
  final double lat;
  final double lng;
  final DateTime createdAt;
  final String note;
  int confirmations;

  /// "Ben de gördüm" dedim mi?
  bool confirmedByMe;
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

/// Triaj sonucu (START yöntemine göre basitleştirilmiş).
/// priority: küçük olan önce müdahale edilir.
enum TriageLevel {
  red('Kırmızı', 'Hemen müdahale gerekiyor', AppColors.emergency, 0),
  critical('Nefes yok', 'Hava yolu açıldı, nefes gelmedi', AppColors.text, 1),
  yellow('Sarı', 'Bekleyebilir, izlenmeli', AppColors.warning, 2),
  green('Yeşil', 'Hafif yaralı, yürüyebiliyor', AppColors.safe, 3);

  const TriageLevel(this.label, this.subtitle, this.color, this.priority);
  final String label;
  final String subtitle;
  final Color color;
  final int priority;
}

/// Yaralıya yapılan müdahalenin durumu.
enum CareStatus {
  waiting('Müdahale bekliyor'),
  treated('Müdahale edildi'),
  handedOver('Ekibe teslim edildi');

  const CareStatus(this.label);
  final String label;
}

class TriageResult {
  TriageResult({
    required this.id,
    required this.number,
    required this.level,
    required this.createdAt,
    this.note = '',
    this.status = CareStatus.waiting,
  });

  final int id;

  /// Ekranda görünen sıra: "Yaralı 1", "Yaralı 2"...
  final int number;
  TriageLevel level;
  final DateTime createdAt;
  String note;
  CareStatus status;
  DateTime? reassessedAt;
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

/// Hızlı seçim için sık görülen hastalık ve sağlık durumları.
const List<String> commonConditions = [
  'Diyabet',
  'Kalp hastalığı',
  'Yüksek tansiyon',
  'Astım / KOAH',
  'Epilepsi',
  'Böbrek hastalığı (diyaliz)',
  'Ciddi alerji',
  'Hareket kısıtlılığı',
  'Görme engeli',
  'İşitme engeli',
  'Hamilelik',
];

/// Aile üyesinin yaş grubu. Deprem çantası listesi buna göre hesaplanır.
enum AgeGroup {
  adult('Yetişkin', Icons.person),
  child('Çocuk', Icons.child_care),
  baby('Bebek', Icons.child_friendly),
  elderly('Yaşlı', Icons.elderly);

  const AgeGroup(this.label, this.icon);
  final String label;
  final IconData icon;
}

class FamilyMember {
  FamilyMember({
    required this.id,
    required this.name,
    required this.relation,
    this.phone = '',
    this.verified = false,
    this.ageGroup = AgeGroup.adult,
    this.livesWithMe = true,
    List<String> conditions = const [],
    this.status = FamilyStatus.unknown,
    this.plan = FamilyPlan.none,
    this.note = '',
    this.updatedBy,
    this.updatedAt,
  }) : conditions = List.of(conditions);

  final int id;
  final String name;
  final String relation;

  /// Hastalıklar ve sağlık durumu (diyabet, hamilelik...). Ekipler müdahalede kullanır.
  final List<String> conditions;

  /// Boşsa kişinin telefonu yok (örneğin küçük çocuk ya da yaşlı).
  final String phone;

  /// Telefon numarası doğrulama koduyla onaylandı mı?
  final bool verified;

  bool get hasPhone => phone.isNotEmpty;

  final AgeGroup ageGroup;

  /// Aynı evde mi yaşıyoruz? Deprem çantası yalnızca aynı evdekileri sayar.
  final bool livesWithMe;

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

/// Hanede yaşayanlar. Profildeki aileden hesaplanır; deprem çantası buna göre çıkar.
class Household {
  const Household({this.adults = 1, this.children = 0, this.babies = 0, this.elderly = 0});

  final int adults;
  final int children;
  final int babies;
  final int elderly;

  int get people => adults + children + babies + elderly;
}

// ---------------- Anlık bildirimler (afet anı) ----------------

/// Afet anında tek dokunuşla gönderilen bildirim.
class QuickReport {
  const QuickReport(
    this.id,
    this.title,
    this.subtitle,
    this.icon,
    this.color, {
    this.urgent = false,
    this.advice = const [],
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;

  /// Acil yardım gerektiren bildirim mi?
  final bool urgent;

  /// Bildirimden sonra kişiye gösterilecek kısa öneriler.
  final List<String> advice;

  bool get isSafe => id == 'safe';
}

class SentReport {
  SentReport(this.report, this.time, {this.serverId});
  final QuickReport report;
  final DateTime time;

  /// Veritabanındaki kimliği (geri almak için).
  int? serverId;
}

const QuickReport _injured = QuickReport(
  'injured',
  'Yaralıyım',
  'Tıbbi yardım lazım',
  Icons.healing,
  AppColors.emergency,
  urgent: true,
  advice: [
    'Kanayan yere temiz bir bezle bastır.',
    'Hareket edemiyorsan olduğun yerde kal; ekipler konumunu görüyor.',
  ],
);

const Map<Disaster, List<QuickReport>> quickReports = {
  Disaster.earthquake: [
    QuickReport('safe', 'Binadan çıktım', 'Güvendeyim', Icons.directions_walk, AppColors.safe),
    QuickReport(
      'trapped',
      'Sıkıştım',
      'Enkaz altındayım',
      Icons.warning_amber_rounded,
      AppColors.emergency,
      urgent: true,
      advice: [
        'Düdük çal ya da bir boruya, duvara vur.',
        'Sürekli bağırıp enerjini tüketme; ses duyunca seslen.',
        'Ağzını ve burnunu bir bezle kapat.',
        'Telefonunun ışığını ve şarjını idareli kullan.',
      ],
    ),
    QuickReport(
      'collapsed',
      'Bina yıkıldı',
      'Bulunduğum bina',
      Icons.domain_disabled,
      AppColors.emergency,
      urgent: true,
      advice: [
        'Yıkılan binaya yaklaşma; artçı sarsıntılar olabilir.',
        'İçeride kalan biri varsa "Biri enkaz altında" bildir.',
      ],
    ),
    _injured,
    QuickReport(
      'someone_trapped',
      'Biri enkaz altında',
      'Yakınımda ses var',
      Icons.person_search,
      AppColors.emergency,
      urgent: true,
      advice: [
        'Kendini tehlikeye atarak enkaza girme.',
        'Sesin geldiği yeri aklında tut, ekiplere tarif et.',
      ],
    ),
    QuickReport(
      'gas_fire',
      'Gaz kaçağı ya da yangın',
      'Çevremde',
      Icons.local_fire_department,
      AppColors.warning,
      advice: ['Elektrik düğmelerine dokunma, alandan uzaklaş.'],
    ),
  ],
  Disaster.flood: [
    QuickReport('safe', 'Güvendeyim', 'Yüksek bir yerdeyim', Icons.verified_user, AppColors.safe),
    QuickReport(
      'water_trapped',
      'Suyla mahsur kaldım',
      'Çıkamıyorum',
      Icons.water_drop,
      AppColors.emergency,
      urgent: true,
      advice: [
        'Binanın en yüksek katına ya da çatıya çık.',
        'Elektrik prizlerinden ve kablolardan uzak dur.',
      ],
    ),
    QuickReport(
      'car_trapped',
      'Araçta mahsurum',
      'Su yükseliyor',
      Icons.directions_car,
      AppColors.emergency,
      urgent: true,
      advice: ['Kemerini çöz, camı aç ya da kır.', 'Camdan çıkıp aracın tavanına çık.'],
    ),
    _injured,
    QuickReport(
      'rising',
      'Su yükseliyor',
      'Bulunduğum sokakta',
      Icons.trending_up,
      AppColors.warning,
      advice: ['Yüksek bir yere geç, akan suya yürüyerek girme.'],
    ),
  ],
  Disaster.fire: [
    QuickReport('safe', 'Güvendeyim', 'Yangından uzaktayım', Icons.verified_user, AppColors.safe),
    QuickReport(
      'fire_trapped',
      'Yangının içinde kaldım',
      'Çıkış yok',
      Icons.local_fire_department,
      AppColors.emergency,
      urgent: true,
      advice: [
        'Kapının altını ıslak bir bezle kapat.',
        'Yere yakın kal, pencereden görünmeye çalış.',
      ],
    ),
    QuickReport(
      'smoke',
      'Dumandan etkilendim',
      'Nefes almakta zorlanıyorum',
      Icons.air,
      AppColors.emergency,
      urgent: true,
      advice: ['Temiz havaya çık, ağzını ve burnunu ıslak bezle kapat.'],
    ),
    _injured,
    QuickReport(
      'approaching',
      'Yangın yaklaşıyor',
      'Evime ya da sokağıma',
      Icons.warning_amber_rounded,
      AppColors.warning,
      advice: ['Rüzgârı arkana alarak uzaklaş, tahliye denirse bekleme.'],
    ),
  ],
};

// ---------------- Gönüllü müdahaleci ----------------

/// Beceri belgesinin durumu.
enum CertStatus {
  none('Belge yok'),
  pending('İnceleniyor'),
  verified('Doğrulandı');

  const CertStatus(this.label);
  final String label;
}

/// "az önce", "12 dk önce", "3 sa önce".
String timeAgo(DateTime time) {
  final minutes = DateTime.now().difference(time).inMinutes;
  if (minutes < 1) return 'az önce';
  if (minutes < 60) return '$minutes dk önce';
  final hours = minutes ~/ 60;
  if (hours < 24) return '$hours sa önce';
  return '${hours ~/ 24} gün önce';
}
