import 'package:flutter/material.dart';

import 'models.dart';
import 'services/api_client.dart';
import 'services/location_service.dart';
import 'services/places_service.dart';
import 'services/session_store.dart';

/// Uygulamanın ortak durumu. Giriş yapılınca veriler DIS MAN API üzerinden
/// SQL Server'a yazılır ve uygulama açılınca oradan geri yüklenir.
class AppState extends ChangeNotifier {
  /// Giriş yapan kullanıcı: 'username' ve 'phone'. Şifre burada tutulmaz.
  Map<String, String>? user;

  // ---- Sunucu (DIS MAN API) ----
  /// Veritabanındaki kullanıcı kimliği. null ise giriş yapılmadı (acil durum ekranı).
  int? userId;

  /// "Beni hatırla" seçildiyse sunucunun verdiği oturum anahtarı.
  String? sessionToken;

  /// Son kaydetme hatası. Ana ekranda küçük bir uyarı olarak görünür.
  String? syncError;
  bool syncing = false;

  Phase phase = Phase.before;
  Disaster disaster = Disaster.earthquake;

  // Profil
  /// Ailenin afet sonrası buluşacağı toplanma alanı.
  String? meetingPoint;

  /// Hastalıklarım ve sağlık durumum.
  final List<String> myConditions = [];

  /// Konum kapalıysa ekiplerin kullanacağı ev adresi.
  String address = '';
  final List<Pet> pets = [];
  final List<Medicine> medicines = [];
  bool shareProfile = true;

  // Aile: üyeler birbirinin adına durum ve karar bildirebilir.
  final List<FamilyMember> family = [];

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
  /// Kullanıcıların bildirdiği tehlikeler. Sunucu bağlanınca herkesinkiler gelir.
  final List<HazardMarker> hazards = [];

  // Konum ve çevredeki gerçek yerler (OpenStreetMap)
  double lat = defaultLat;
  double lng = defaultLng;

  /// true: telefonun gerçek konumu. false: varsayılan konum (Sakarya merkez).
  bool locationReal = false;

  /// Konumun semt adı, ör. "Sakarya, Serdivan". Bulunamadıysa null.
  String? placeName;
  String? locationError;
  bool locating = false;

  List<RealPlace> places = [];
  bool placesLoading = false;
  String? placesError;
  DateTime? placesUpdatedAt;

  /// true: internet yok, son kaydedilen liste gösteriliyor.
  bool placesFromCache = false;

  /// Konumu alır, sonra çevredeki yerleri yükler.
  Future<void> refreshLocation() async {
    if (locating) return;
    locating = true;
    notifyListeners();
    final result = await fetchLocation();
    lat = result.lat;
    lng = result.lng;
    locationReal = result.real;
    locationError = result.error;
    locating = false;
    notifyListeners();
    fetchPlaceName(lat, lng).then((name) {
      placeName = name;
      notifyListeners();
    });
    if (result.real) {
      // AFAD ekipleri son konumu görebilsin.
      _push((id) => Api.post('/users/$id/location', {'latitude': lat, 'longitude': lng}),
          quiet: true);
    }
    await loadPlaces();
  }

  Future<void> loadPlaces() async {
    if (placesLoading) return;
    placesLoading = true;
    placesError = null;
    notifyListeners();
    try {
      final result = await fetchNearbyPlaces(lat, lng);
      places = result.places;
      placesFromCache = result.fromCache;
      placesUpdatedAt = DateTime.now();
    } catch (e) {
      placesError = 'Yerler yüklenemedi. İnternet bağlantını kontrol et.';
    }
    placesLoading = false;
    notifyListeners();
  }

  List<RealPlace> placesOf(Set<PlaceKind> kinds) =>
      places.where((p) => kinds.contains(p.kind)).toList();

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
  void setMeetingPoint(String? name) {
    meetingPoint = name;
    notifyListeners();
  }

  void setMyConditions(List<String> value) {
    myConditions
      ..clear()
      ..addAll(value);
    notifyListeners();
    _push((id) => Api.post('/users/$id/illnesses', {'names': value}));
  }

  void setMemberConditions(FamilyMember member, List<String> value) {
    member.conditions
      ..clear()
      ..addAll(value);
    notifyListeners();
    _push((_) => Api.post('/family/${member.id}/illnesses', {'names': value}));
  }

  void setAddress(String value) {
    address = value;
    notifyListeners();
    final text = value.trim();
    if (text.isEmpty) return;
    _push((id) => Api.post('/users/$id/address',
        {'address_desc': text.length > 250 ? text.substring(0, 250) : text}));
  }

  void addPet(Pet pet) {
    pets.add(pet);
    notifyListeners();
    _push((id) async {
      final list = await Api.post('/users/$id/pets',
          {'name': _cut(pet.name, 50), 'kind': _cut(pet.kind, 50), 'note': _cut(pet.note, 100)});
      if (list is List && list.isNotEmpty) pet.serverId = list.last['petID'] as int?;
    });
  }

  void removePet(Pet pet) {
    pets.remove(pet);
    notifyListeners();
    final serverId = pet.serverId;
    if (serverId != null) _push((id) => Api.post('/users/$id/pets/$serverId/delete'));
  }

  void addMedicine(Medicine medicine) {
    medicines.add(medicine);
    notifyListeners();
    _push((id) async {
      final list = await Api.post('/users/$id/medicines',
          {'name': _cut(medicine.name, 50), 'dose': _cut(medicine.dose, 100)});
      if (list is List && list.isNotEmpty) medicine.serverId = list.last['user_medID'] as int?;
    });
  }

  void removeMedicine(Medicine medicine) {
    medicines.remove(medicine);
    notifyListeners();
    final serverId = medicine.serverId;
    if (serverId != null) _push((id) => Api.post('/users/$id/medicines/$serverId/delete'));
  }

  void setShareProfile(bool value) {
    shareProfile = value;
    notifyListeners();
  }

  // ---- Anlık bildirimler ----
  final List<SentReport> sentReports = [];

  void sendReport(QuickReport report) {
    final sent = SentReport(report, DateTime.now());
    sentReports.insert(0, sent);
    _push((id) async {
      final row = await Api.post('/users/$id/reports', {
        'disaster': disaster.name,
        'report_code': report.id,
        'latitude': lat,
        'longitude': lng,
      });
      if (row is Map) sent.serverId = row['reportID'] as int?;
    });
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
    final serverId = sent.serverId;
    if (serverId != null) _push((_) => Api.post('/reports/$serverId/cancel'));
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
    final packed = bagPacked.contains(id);
    // Bazı ürünler (ilaçlar) sunucuda farklı kodla tutulur; onların hatası gösterilmez.
    _push((u) => Api.post('/users/$u/bag/$id', {'is_packed': packed}), quiet: true);
  }

  void setBagExpiry(String id, DateTime date) {
    bagExpiry[id] = date;
    notifyListeners();
    final day = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    _push((u) => Api.post('/users/$u/bag/$id', {'expiry_date': day}), quiet: true);
  }

  void clearBagExpiry(String id) {
    bagExpiry.remove(id);
    notifyListeners();
    _push((u) => Api.post('/users/$u/bag/$id', {'clear_expiry': true}), quiet: true);
  }

  // ---- Hazırlık uygulamaları ----
  void togglePrep(String id) {
    if (!completedPrep.remove(id)) completedPrep.add(id);
    notifyListeners();
    if (completedPrep.contains(id)) {
      _push((u) => Api.post('/users/$u/prep/$id/complete'), quiet: true);
    }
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
    _push((_) => Api.post('/family/${member.id}/delete'));
  }

  /// Aile üyesinin telefonuna doğrulama kodu gönderir.
  /// Giriş yapılmadıysa kod telefonda üretilir. SMS servisi yokken kod demoCode'da döner.
  Future<({int? verificationId, String? demoCode})> sendFamilyCode(String phone) async {
    final id = userId;
    if (id == null) {
      final code = (1000 + DateTime.now().microsecond % 9000).toString();
      return (verificationId: null, demoCode: code);
    }
    final r = await Api.post('/users/$id/family/send-code', {'phone': phone}) as Map;
    return (verificationId: r['verification_id'] as int?, demoCode: r['demo_code'] as String?);
  }

  /// Aile üyesini veritabanına kaydeder ve listeye ekler. Kod yanlışsa ApiException fırlatır.
  Future<FamilyMember> createFamilyMember({
    required String name,
    required String relation,
    required AgeGroup ageGroup,
    required bool livesWithMe,
    required List<String> conditions,
    String? phone,
    int? verificationId,
    String? code,
  }) async {
    final id = userId;
    final FamilyMember member;
    if (id == null) {
      member = FamilyMember(
        id: nextId(),
        name: name,
        relation: relation,
        phone: phone ?? '',
        verified: phone != null,
        ageGroup: ageGroup,
        livesWithMe: livesWithMe,
        conditions: conditions,
      );
    } else {
      final row = await Api.post('/users/$id/family', {
        'name': _cut(name, 50),
        'relation': _cut(relation, 50),
        'age_group': ageGroup.name,
        'lives_with_me': livesWithMe,
        'phone': phone,
        'verification_id': verificationId,
        'code': code,
        'illnesses': conditions,
      });
      member = _familyFromJson(row as Map);
    }
    family.add(member);
    notifyListeners();
    return member;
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
    _push((_) => Api.post('/family/${member.id}/status', {
          'status': status?.name,
          'plan': plan?.name,
          'note': note == null ? null : _cut(note, 250),
          'updated_by': _cut(user?['username'] ?? 'Aile üyesi', 100),
        }));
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
    final details = [
      if (request.urgent) 'ACİL',
      if (request.deliverTo.isNotEmpty) 'Teslim: ${request.deliverTo}',
      if (request.note.isNotEmpty) request.note,
    ].join(' · ');
    _push((id) async {
      final row = await Api.post('/users/$id/needs', {
        'item_name': _cut(request.item, 50),
        'quantity': request.quantity.clamp(1, 1000),
        'note': details.isEmpty ? null : _cut(details, 250),
        'latitude': lat,
        'longitude': lng,
      });
      if (row is Map && row['needID'] != null) request.id = row['needID'] as int;
    });
  }

  void advanceNeed(NeedRequest request) {
    final next = request.status.index + 1;
    if (next < NeedStatus.values.length) {
      request.status = NeedStatus.values[next];
      request.statusTimes[request.status] = DateTime.now();
      notifyListeners();
      _push((_) => Api.post('/needs/${request.id}/advance'));
    }
  }

  /// "İhtiyacım giderildi".
  void resolveNeed(NeedRequest request) {
    request.status = NeedStatus.resolved;
    request.statusTimes[NeedStatus.resolved] = DateTime.now();
    notifyListeners();
    _push((_) => Api.post('/needs/${request.id}/status/resolved'));
  }

  void removeNeed(NeedRequest request) {
    needs.remove(request);
    notifyListeners();
  }

  // ---- Tehlikeler ----
  void addHazard(HazardMarker marker) {
    hazards.add(marker);
    notifyListeners();
    _push((id) async {
      final row = await Api.post('/hazards', {
        'user_id': id,
        'hazard_type': marker.type.name,
        'latitude': marker.lat,
        'longitude': marker.lng,
      });
      if (row is Map && row['hazardID'] != null) marker.id = row['hazardID'] as int;
    });
  }

  void confirmHazard(HazardMarker marker) {
    if (marker.confirmedByMe) return;
    marker.confirmations++;
    marker.confirmedByMe = true;
    notifyListeners();
    _push((_) => Api.post('/hazards/${marker.id}/confirm'));
  }

  void removeHazard(HazardMarker marker) {
    hazards.remove(marker);
    notifyListeners();
    _push((_) => Api.post('/hazards/${marker.id}/resolve'));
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

  void reassessTriage(TriageResult result, TriageLevel level, String note) {
    result.level = level;
    result.note = note;
    result.reassessedAt = DateTime.now();
    notifyListeners();
  }

  /// Bekliyor → müdahale edildi → ekibe teslim edildi.
  void advanceTriageStatus(TriageResult result) {
    if (result.status.index < CareStatus.values.length - 1) {
      result.status = CareStatus.values[result.status.index + 1];
      notifyListeners();
    }
  }

  void removeTriage(TriageResult result) {
    triageResults.remove(result);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Sunucu: giriş, çıkış, yükleme
  // ---------------------------------------------------------------------------

  /// Giriş ya da kayıttan sonra çağrılır. Kullanıcının kayıtlı verilerini yükler.
  Future<void> signIn(Map<String, dynamic> json, {String? token}) async {
    _resetUserData();
    userId = json['userID'] as int;
    user = {'username': '${json['username'] ?? ''}', 'phone': '${json['phone'] ?? ''}'};
    sessionToken = token;
    notifyListeners();
    await loadFromServer();
  }

  /// Çıkış: oturum anahtarını siler, telefondaki kullanıcı verilerini temizler.
  Future<void> signOut() async {
    final token = sessionToken;
    if (token != null) {
      try {
        await Api.post('/auth/logout', {'token': token});
      } catch (_) {
        // Sunucuya ulaşılamasa da çıkış yapılır.
      }
    }
    await SessionStore.clearToken();
    _resetUserData();
    userId = null;
    user = null;
    sessionToken = null;
    syncError = null;
    notifyListeners();
  }

  /// Kullanıcının veritabanındaki her şeyini çeker.
  Future<void> loadFromServer() async {
    final id = userId;
    if (id == null) return;
    syncing = true;
    notifyListeners();
    try {
      final r = await Future.wait([
        Api.get('/users/$id'),
        Api.get('/users/$id/family'),
        Api.get('/users/$id/bag'),
        Api.get('/users/$id/prep'),
        Api.get('/users/$id/reports'),
        Api.get('/users/$id/needs'),
        Api.get('/hazards'),
      ]);
      _applyProfile(r[0] as Map);
      family
        ..clear()
        ..addAll((r[1] as List).map((e) => _familyFromJson(e as Map)));
      _applyBag(r[2] as Map);
      completedPrep
        ..clear()
        ..addAll((r[3] as List).map((e) => '${(e as Map)['prep_code']}'));
      _applyReports(r[4] as List);
      needs
        ..clear()
        ..addAll((r[5] as List).map((e) => _needFromJson(e as Map)));
      hazards
        ..clear()
        ..addAll((r[6] as List).map((e) => _hazardFromJson(e as Map)).whereType<HazardMarker>());
      syncError = null;
    } on ApiException catch (e) {
      syncError = e.message;
    } catch (e) {
      syncError = 'Veriler okunamadı: $e';
    }
    syncing = false;
    notifyListeners();
  }

  /// Sunucuya yazar; giriş yapılmadıysa hiçbir şey yapmaz.
  /// Hata olursa syncError dolar (quiet ise gösterilmez).
  void _push(Future<dynamic> Function(int userId) call, {bool quiet = false}) {
    final id = userId;
    if (id == null) return;
    call(id).then<void>((_) {
      if (syncError != null && !quiet) {
        syncError = null;
        notifyListeners();
      }
    }, onError: (Object e) {
      if (quiet) return;
      syncError = e is ApiException ? e.message : 'Kaydedilemedi: $e';
      notifyListeners();
    });
  }

  void clearSyncError() {
    syncError = null;
    notifyListeners();
  }

  void _resetUserData() {
    address = '';
    meetingPoint = null;
    myConditions.clear();
    pets.clear();
    medicines.clear();
    family.clear();
    bagPacked.clear();
    bagExpiry.clear();
    completedPrep.clear();
    sentReports.clear();
    needs.clear();
    floodReports.clear();
    myStatus = FamilyStatus.unknown;
    myStatusAt = null;
    isVolunteer = false;
    volunteerSkills.clear();
    volunteerEquipment.clear();
    volunteerCerts.clear();
    volunteerHelped = 0;
    activeCallId = null;
    closedCalls.clear();
  }

  void _applyProfile(Map p) {
    final addr = p['address'];
    address = addr is Map ? '${addr['address_desc'] ?? ''}' : '';
    myConditions
      ..clear()
      ..addAll(((p['illnesses'] as List?) ?? const []).map((e) => '${(e as Map)['illnes_desc']}'));
    medicines
      ..clear()
      ..addAll(((p['medicines'] as List?) ?? const []).map((e) {
        final m = e as Map;
        return Medicine(
          name: '${m['name'] ?? ''}',
          dose: '${m['dose'] ?? ''}',
          serverId: m['user_medID'] as int?,
        );
      }));
    pets
      ..clear()
      ..addAll(((p['pets'] as List?) ?? const []).map((e) {
        final m = e as Map;
        return Pet(
          name: '${m['name'] ?? ''}',
          kind: '${m['kind'] ?? ''}',
          note: '${m['note'] ?? ''}',
          serverId: m['petID'] as int?,
        );
      }));
  }

  void _applyBag(Map bag) {
    bagPacked.clear();
    bagExpiry.clear();
    for (final c in (bag['categories'] as List?) ?? const []) {
      for (final item in ((c as Map)['items'] as List?) ?? const []) {
        final i = item as Map;
        final code = '${i['item_code']}';
        if (_bool(i['is_packed'])) bagPacked.add(code);
        final expiry = _date(i['expiry_date']);
        if (expiry != null) bagExpiry[code] = expiry;
      }
    }
  }

  void _applyReports(List rows) {
    sentReports.clear();
    for (final e in rows) {
      final r = e as Map;
      if (_bool(r['is_cancelled'])) continue;
      final d = _enumByName(Disaster.values, r['disaster_code']);
      if (d == null) continue;
      QuickReport? report;
      for (final q in quickReports[d] ?? const <QuickReport>[]) {
        if (q.id == r['report_code']) report = q;
      }
      if (report == null) continue;
      sentReports.add(SentReport(report, _date(r['create_date']) ?? DateTime.now(),
          serverId: r['reportID'] as int?));
    }
    if (sentReports.isNotEmpty) {
      final latest = sentReports.first;
      myStatus = latest.report.isSafe
          ? FamilyStatus.safe
          : (latest.report.urgent ? FamilyStatus.needsHelp : FamilyStatus.unknown);
      myStatusAt = latest.time;
    }
  }

  FamilyMember _familyFromJson(Map m) => FamilyMember(
        id: m['familyID'] as int,
        name: '${m['family_name'] ?? ''}',
        relation: '${m['relation'] ?? ''}',
        phone: '${m['family_phone'] ?? ''}',
        verified: _bool(m['is_verified']),
        ageGroup: _enumByName(AgeGroup.values, m['age_group_code']) ?? AgeGroup.adult,
        livesWithMe: _bool(m['lives_with_me']),
        conditions: ((m['illnesses'] as List?) ?? const []).map((e) => '$e').toList(),
        status: _enumByName(FamilyStatus.values, m['status_code']) ?? FamilyStatus.unknown,
        plan: _enumByName(FamilyPlan.values, m['plan_code']) ?? FamilyPlan.none,
        note: '${m['status_note'] ?? ''}',
        updatedBy: m['status_updated_by'] as String?,
        updatedAt: _date(m['status_updated_at']),
      );

  NeedRequest _needFromJson(Map m) => NeedRequest(
        id: m['needID'] as int,
        item: '${m['item_name'] ?? ''}',
        quantity: (m['quantity'] as num?)?.toInt() ?? 1,
        note: '${m['note'] ?? ''}',
        createdAt: _date(m['create_date']) ?? DateTime.now(),
        urgent: '${m['note'] ?? ''}'.startsWith('ACİL'),
        status: _enumByName(NeedStatus.values, m['status_code']) ?? NeedStatus.received,
      );

  HazardMarker? _hazardFromJson(Map m) {
    final type = _enumByName(HazardType.values, m['hazard_code']);
    final lat = m['latitude'] as num?;
    final lng = m['longitude'] as num?;
    if (type == null || lat == null || lng == null) return null;
    return HazardMarker(
      id: m['hazardID'] as int,
      type: type,
      lat: lat.toDouble(),
      lng: lng.toDouble(),
      createdAt: _date(m['create_date']) ?? DateTime.now(),
      confirmations: (m['confirmations'] as num?)?.toInt() ?? 1,
    );
  }
}

T? _enumByName<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}

bool _bool(Object? v) => v == true || v == 1 || v == '1' || v == 'true';

DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse('$v');

String _cut(String text, int max) => text.length > max ? text.substring(0, max) : text;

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
