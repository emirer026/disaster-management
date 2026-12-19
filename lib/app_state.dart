import 'package:flutter/material.dart';

import 'models.dart';

/// Uygulamanın ortak durumu. Şimdilik veriler telefonda, bellekte tutuluyor.
/// Sunucu (örneğin Supabase) daha sonra buraya bağlanacak.
class AppState extends ChangeNotifier {
  Map<String, String>? user;

  Phase phase = Phase.before;
  Disaster disaster = Disaster.earthquake;

  // Profil
  /// Hastalıklarım ve sağlık durumum.
  final List<String> myConditions = [];

  /// Konum kapalıysa ekiplerin kullanacağı ev adresi.
  String address = '';
  final List<Pet> pets = [];
  final List<Medicine> medicines = [];
  bool shareProfile = true;

  // Aile: üyeler birbirinin adına durum ve karar bildirebilir.
  final List<FamilyMember> family = [
    FamilyMember(
      id: 1,
      name: 'Ayşe',
      relation: 'Anne',
      phone: '0555 000 00 00',
      verified: true,
      status: FamilyStatus.noPhone,
      plan: FamilyPlan.goToGathering,
      note: 'Telefonu evde kaldı, Kent Parkı\'na gidiyor.',
      updatedBy: 'Mehmet (Baba)',
      updatedAt: DateTime.now().subtract(const Duration(minutes: 8)),
    ),
  ];

  // Benim durumum (afet anında)
  FamilyStatus myStatus = FamilyStatus.unknown;
  DateTime? myStatusAt;

  // Akıllı deprem çantası
  /// Hane: ben (yetişkin) ve profildeki ailemden aynı evde yaşayanlar.
  Household get household {
    final home = family.where((m) => m.livesWithMe);
    int count(AgeGroup g) => home.where((m) => m.ageGroup == g).length;
    return Household(
      adults: 1 + count(AgeGroup.adult),
      children: count(AgeGroup.child),
      babies: count(AgeGroup.baby),
      elderly: count(AgeGroup.elderly),
    );
  }

  final Set<String> bagPacked = {};
  final Map<String, DateTime> bagExpiry = {};

  // Tamamlanan hazırlık uygulamaları (simülasyon, deprem çantası...)
  final Set<String> completedPrep = {};

  // Mevsimsel hazırlık listesinde işaretlenenler
  final Set<String> seasonalDone = {};

  // Gönüllü müdahaleci
  bool isVolunteer = false;
  final Set<String> volunteerSkills = {};
  bool volunteerAvailable = true;
  bool volunteerNight = false;
  double volunteerRadiusKm = 2;
  final Set<String> volunteerEquipment = {};
  final Map<String, CertStatus> volunteerCerts = {};
  int volunteerHelped = 0;
  String? activeCallId;
  final Set<String> closedCalls = {};

  // Bildirimler
  final List<NeedRequest> needs = [];
  final List<FloodReport> floodReports = [];
  final List<TriageResult> triageResults = [];
  final List<HazardMarker> hazards = [
    HazardMarker(
      id: 1,
      type: HazardType.roadCollapse,
      x: 0.32,
      y: 0.38,
      createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
      confirmations: 4,
    ),
    HazardMarker(
      id: 2,
      type: HazardType.gasLeak,
      x: 0.68,
      y: 0.62,
      createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
      confirmations: 2,
    ),
  ];

  int _nextId = 100;
  int nextId() => _nextId++;

  void setPhase(Phase value) {
    if (phase == value) return;
    phase = value;
    notifyListeners();
  }

  void setDisaster(Disaster value) {
    if (disaster == value) return;
    disaster = value;
    notifyListeners();
  }

  // ---- Profil ----
  void setMyConditions(List<String> value) {
    myConditions
      ..clear()
      ..addAll(value);
    notifyListeners();
  }

  void setMemberConditions(FamilyMember member, List<String> value) {
    member.conditions
      ..clear()
      ..addAll(value);
    notifyListeners();
  }

  void setAddress(String value) {
    address = value;
    notifyListeners();
  }

  void addPet(Pet pet) {
    pets.add(pet);
    notifyListeners();
  }

  void removePet(Pet pet) {
    pets.remove(pet);
    notifyListeners();
  }

  void addMedicine(Medicine medicine) {
    medicines.add(medicine);
    notifyListeners();
  }

  void removeMedicine(Medicine medicine) {
    medicines.remove(medicine);
    notifyListeners();
  }

  void setShareProfile(bool value) {
    shareProfile = value;
    notifyListeners();
  }

  // ---- Anlık bildirimler ----
  final List<SentReport> sentReports = [];

  void sendReport(QuickReport report) {
    sentReports.insert(0, SentReport(report, DateTime.now()));
    if (report.isSafe) {
      myStatus = FamilyStatus.safe;
    } else if (report.urgent) {
      myStatus = FamilyStatus.needsHelp;
    }
    myStatusAt = DateTime.now();
    notifyListeners();
  }

  void cancelReport(SentReport sent) {
    sentReports.remove(sent);
    myStatus = FamilyStatus.unknown;
    notifyListeners();
  }

  // ---- Benim durumum ----
  void setMyStatus(FamilyStatus value) {
    myStatus = value;
    myStatusAt = DateTime.now();
    notifyListeners();
  }

  // ---- Deprem çantası ----
  void toggleBagItem(String id) {
    if (!bagPacked.remove(id)) bagPacked.add(id);
    notifyListeners();
  }

  void setBagExpiry(String id, DateTime date) {
    bagExpiry[id] = date;
    notifyListeners();
  }

  void clearBagExpiry(String id) {
    bagExpiry.remove(id);
    notifyListeners();
  }

  // ---- Hazırlık uygulamaları ----
  void togglePrep(String id) {
    if (!completedPrep.remove(id)) completedPrep.add(id);
    notifyListeners();
  }

  // ---- Mevsimsel hazırlık ----
  void toggleSeasonal(String item) {
    if (!seasonalDone.remove(item)) seasonalDone.add(item);
    notifyListeners();
  }

  // ---- Aile ----
  void addFamilyMember(FamilyMember member) {
    family.add(member);
    notifyListeners();
  }

  void removeFamilyMember(FamilyMember member) {
    family.remove(member);
    notifyListeners();
  }

  /// Aile üyesi adına durum, karar ya da not bildirir.
  void updateFamilyMember(
    FamilyMember member, {
    FamilyStatus? status,
    FamilyPlan? plan,
    String? note,
  }) {
    if (status != null) member.status = status;
    if (plan != null) member.plan = plan;
    if (note != null) member.note = note;
    member.updatedBy = 'Sen';
    member.updatedAt = DateTime.now();
    notifyListeners();
  }

  // ---- Gönüllü ----
  void setVolunteer(bool value) {
    isVolunteer = value;
    if (!value) activeCallId = null;
    notifyListeners();
  }

  void setVolunteerAvailable(bool value) {
    volunteerAvailable = value;
    notifyListeners();
  }

  void setVolunteerNight(bool value) {
    volunteerNight = value;
    notifyListeners();
  }

  void setVolunteerRadius(double km) {
    volunteerRadiusKm = km;
    notifyListeners();
  }

  void toggleEquipment(String item) {
    if (!volunteerEquipment.remove(item)) volunteerEquipment.add(item);
    notifyListeners();
  }

  /// Demo: belge yüklenir, birkaç saniye sonra doğrulanmış sayılır.
  void uploadCert(String skill) {
    volunteerCerts[skill] = CertStatus.pending;
    notifyListeners();
    Future.delayed(const Duration(seconds: 3), () {
      if (volunteerCerts[skill] == CertStatus.pending) {
        volunteerCerts[skill] = CertStatus.verified;
        notifyListeners();
      }
    });
  }

  void acceptCall(String id) {
    activeCallId = id;
    notifyListeners();
  }

  void cancelCall() {
    activeCallId = null;
    notifyListeners();
  }

  void completeCall() {
    final id = activeCallId;
    if (id == null) return;
    closedCalls.add(id);
    volunteerHelped++;
    activeCallId = null;
    notifyListeners();
  }

  void dismissCall(String id) {
    closedCalls.add(id);
    notifyListeners();
  }

  void toggleSkill(String skill) {
    if (!volunteerSkills.remove(skill)) volunteerSkills.add(skill);
    notifyListeners();
  }

  // ---- İhtiyaç ----
  void addNeed(NeedRequest request) {
    needs.insert(0, request);
    notifyListeners();
  }

  void advanceNeed(NeedRequest request) {
    final next = request.status.index + 1;
    if (next < NeedStatus.values.length) {
      request.status = NeedStatus.values[next];
      notifyListeners();
    }
  }

  // ---- Tehlikeler ----
  void addHazard(HazardMarker marker) {
    hazards.add(marker);
    notifyListeners();
  }

  void confirmHazard(HazardMarker marker) {
    marker.confirmations++;
    notifyListeners();
  }

  void removeHazard(HazardMarker marker) {
    hazards.remove(marker);
    notifyListeners();
  }

  // ---- Sel ----
  void addFloodReport(FloodReport report) {
    floodReports.insert(0, report);
    notifyListeners();
  }

  // ---- Triaj ----
  void addTriage(TriageResult result) {
    triageResults.insert(0, result);
    notifyListeners();
  }
}

/// Tüm uygulamanın kullandığı tek durum nesnesi.
final AppState appState = AppState();

/// Ekranların durumu okuyup değişince yeniden çizilmesini sağlar.
/// Kullanım: final state = AppScope.of(context);
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required super.notifier, required super.child});

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope?.notifier ?? appState;
  }
}
