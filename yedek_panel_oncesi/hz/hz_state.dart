import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import 'hz_data.dart';
import 'hz_firebase.dart';
import 'whistle.dart';

/// Uygulamanın tüm durumu. Veriler Firestore'dan canlı dinlenir; ekranlar
/// buradaki listeleri gösterir, eylemler Firestore'a yazar.
class HzState extends ChangeNotifier {
  // Gezinme
  String activeTab = 'once';
  String? subScreen;
  String disasterType = 'deprem';

  // Oturum ve profil
  String? uid;
  bool isAdmin = false;
  String userName = '';
  String city = 'Sakarya, Adapazarı';
  String bloodType = '';
  String allergies = '';
  String medication = '';
  Map<String, Timestamp> _lastRead = {};

  String get firstName {
    final parts = userName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Kullanıcı' : parts.first;
  }

  String get surname {
    final parts = userName.trim().split(RegExp(r'\s+'));
    return parts.length > 1 ? parts.last : '';
  }

  String get initials {
    final parts = userName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  String get bloodLabel => bloodType.isEmpty ? '—' : bloodType;

  // Kullanıcı durumu
  final List<BagItem> bagItems = initialBagItems();
  bool simulationDone = false;
  bool get familyProfileDone => familyMembers.isNotEmpty;
  bool isSafeReported = false;
  String safeTime = '';
  String? _safeReportId;

  // Alt ekran durumları
  FirstAidTopic? activeFirstAid;
  final TextEditingController firstAidQuery = TextEditingController();
  String selectedReason = 'r1';
  final TextEditingController responderNote = TextEditingController();
  Volunteer? responderDispatched;

  final List<String> volunteerSkills = ['İlk yardım', 'KPR'];
  bool volunteerDocUploaded = false;
  VolunteerApplication? myApplication;
  bool get isVolunteerRegistered => myApplication != null && myApplication!.status != 2;

  final Map<String, int> supplyCart = {'s1': 1, 's3': 2};
  List<SupplyRequest> submittedRequests = [];

  List<Hazard> hazards = [];

  final List<Conversation> conversations = emptyConversations();
  String? openChatId;
  final TextEditingController chatDraft = TextEditingController();

  List<FamilyMember> familyMembers = [];
  final TextEditingController newMemberName = TextEditingController();

  // Acil araçlar
  bool sosOpen = false;
  EmergencyAction? triageModal;
  bool whistleActive = false;
  bool flashlightActive = false;
  String? toastMsg;
  Timer? _toastTimer;

  // Filtreler
  String bagFilter = 'Tümü';
  int simIndex = 0;
  String? simSelected;
  String nearbyCat = 'Tümü';

  // Yetkili paneli
  List<EmergencyReport> reports = [];
  List<VolunteerApplication> applications = [];
  List<SupplyRequest> adminRequests = [];

  final List<StreamSubscription<dynamic>> _subs = [];
  bool _adminAttached = false;

  HzState() {
    for (final i in bagItems) {
      i.checked = false;
    }
    firstAidQuery.addListener(notifyListeners);
  }

  // ---------------------------------------------------------------- türetilen

  int get bagCheckedCount => bagItems.where((i) => i.checked).length;
  bool get bagDone => bagCheckedCount >= 12;
  int get completedModules =>
      (familyProfileDone ? 1 : 0) + (simulationDone ? 1 : 0) + (bagDone ? 1 : 0);
  int get unreadTotal => conversations.fold(0, (sum, c) => sum + c.unread);
  DisasterContext get contextInfo => disasterContexts.firstWhere((d) => d.id == disasterType);

  /// Görünüm değişince kaydırma başa döner.
  String get viewKey => '$activeTab|$subScreen|$openChatId|${activeFirstAid?.id}';

  bool get signedIn => uid != null;

  // ---------------------------------------------------------------- yardımcı

  static String nowClock() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }

  void showToast(String message) {
    _toastTimer?.cancel();
    _set(() => toastMsg = message);
    _toastTimer = Timer(const Duration(milliseconds: 3200), () {
      if (toastMsg == message) _set(() => toastMsg = null);
    });
  }

  void closeToast() => _set(() => toastMsg = null);

  /// Firestore yazımı; hata olursa kullanıcıya kısa bir mesaj gösterir.
  Future<bool> _write(Future<void> Function() action) async {
    if (uid == null) {
      showToast('Bunun için giriş yapmalısın. Hayati tehlikede önce 112’yi ara.');
      return false;
    }
    try {
      await action();
      return true;
    } on FirebaseException catch (e) {
      showToast(e.code == 'permission-denied'
          ? 'Bu işlem için yetkin yok.'
          : 'Kaydedilemedi, internet bağlantını kontrol et.');
      return false;
    }
  }

  // ---------------------------------------------------------------- oturum

  /// Giriş yapan kullanıcının verilerini dinlemeye başlar.
  void attach(User user, {bool admin = false}) {
    if (uid == user.uid) {
      if (admin && !_adminAttached) {
        _adminAttached = true;
        _attachAdmin();
        notifyListeners();
      }
      return;
    }
    detach();
    _adminAttached = admin;
    uid = user.uid;
    userName = user.displayName ?? '';
    final me = user.uid;

    _listen(HzFirebase.userDoc(me).snapshots(), (DocumentSnapshot<Map<String, dynamic>> snap) {
      final d = snap.data() ?? {};
      userName = (d['name'] as String?) ?? userName;
      city = (d['city'] as String?) ?? city;
      bloodType = (d['bloodType'] as String?) ?? '';
      allergies = (d['allergies'] as String?) ?? '';
      medication = (d['medication'] as String?) ?? '';
      isAdmin = d['isAdmin'] == true;
      simulationDone = d['simulationDone'] == true;
      final checked = Set<String>.from((d['bagChecked'] as List?) ?? const []);
      for (final i in bagItems) {
        i.checked = checked.contains(i.id);
      }
      final safe = (d['safe'] as Map?) ?? const {};
      isSafeReported = safe['reported'] == true;
      safeTime = (safe['time'] as String?) ?? '';
      _safeReportId = safe['reportId'] as String?;
      _lastRead = {
        for (final e in ((d['lastRead'] as Map?) ?? const {}).entries)
          if (e.value is Timestamp) e.key as String: e.value as Timestamp,
      };
      _updateConversationMeta();
      _recountUnread();
    });

    _listen(HzFirebase.family(me).snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      final docs = q.docs.toList()..sort((a, b) => _ts(a.data()['createdAt']).compareTo(_ts(b.data()['createdAt'])));
      familyMembers = [
        for (final d in docs)
          FamilyMember(
            d.id,
            (d.data()['name'] as String?) ?? '',
            (d.data()['relation'] as String?) ?? 'Aile Üyesi',
            (d.data()['blood'] as String?) ?? 'Bilinmiyor',
            (d.data()['note'] as String?) ?? '',
          ),
      ];
      _updateConversationMeta();
    });

    _listen(HzFirebase.requests.where('uid', isEqualTo: me).snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      submittedRequests = _requestsFrom(q);
    });

    _listen(HzFirebase.applications.doc(me).snapshots(), (DocumentSnapshot<Map<String, dynamic>> snap) {
      myApplication = snap.exists ? _applicationFrom(snap) : null;
    });

    _listen(HzFirebase.hazards.orderBy('createdAt', descending: true).limit(50).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      hazards = [
        for (final d in q.docs)
          Hazard(
            d.id,
            (d.data()['title'] as String?) ?? '',
            (d.data()['location'] as String?) ?? '',
            (d.data()['distance'] as String?) ?? '',
            hzTime(d.data()['createdAt']),
            d.data()['high'] != false,
          )..status = (d.data()['status'] as int?) ?? 0,
      ];
    });

    _listenChannel('c1', HzFirebase.familyChannel(me));
    _listenChannel('c2', HzFirebase.afadChannel);
    _listenChannel('c3', HzFirebase.volunteerChannel(me));

    if (admin) _attachAdmin();
    notifyListeners();
  }

  void _attachAdmin() {
    _listen(HzFirebase.reports.orderBy('createdAt', descending: true).limit(200).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      reports = [
        for (final d in q.docs)
          EmergencyReport(
            id: d.id,
            kind: (d.data()['kind'] as String?) ?? '',
            title: (d.data()['title'] as String?) ?? '',
            sub: (d.data()['sub'] as String?) ?? '',
            person: (d.data()['person'] as String?) ?? '',
            detail: (d.data()['detail'] as String?) ?? '',
            location: (d.data()['location'] as String?) ?? '',
            time: hzTime(d.data()['createdAt']),
            icon: reportIcon((d.data()['kind'] as String?) ?? ''),
            urgent: d.data()['urgent'] == true,
            status: (d.data()['status'] as int?) ?? 0,
          ),
      ];
    });
    _listen(HzFirebase.requests.snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      adminRequests = _requestsFrom(q);
    });
    _listen(HzFirebase.applications.snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      applications = [for (final d in q.docs) _applicationFrom(d)]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
    _seedIfEmpty();
  }

  /// Boş bir Firestore'da AFAD kanalına ilk duyuruları ve örnek tehlikeleri yazar.
  Future<void> _seedIfEmpty() async {
    final me = uid;
    if (me == null) return;
    try {
      final afad = await HzFirebase.messages(HzFirebase.afadChannel).limit(1).get();
      if (afad.docs.isEmpty) {
        for (final text in seedAnnouncements) {
          await HzFirebase.messages(HzFirebase.afadChannel).add({
            'uid': me,
            'fromUser': false,
            'sender': 'AFAD',
            'text': text,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      final hz = await HzFirebase.hazards.limit(1).get();
      if (hz.docs.isEmpty) {
        for (final h in const [
          ('Doğalgaz kokusu şüphesi', 'Çark Caddesi No: 42', '420 m', true),
          ('Kopan elektrik hattı', '9. Cadde kavşağı', '650 m', true),
          ('Yol yüzeyinde çatlak', 'Atatürk Bulvarı yan yol', '1,1 km', false),
        ]) {
          await HzFirebase.hazards.add({
            'uid': me,
            'title': h.$1,
            'location': h.$2,
            'distance': h.$3,
            'high': h.$4,
            'status': 0,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
    } on FirebaseException catch (_) {
      // Kurallar izin vermiyorsa (isAdmin değil) sessizce geçilir.
    }
  }

  void _listen<T>(Stream<T> stream, void Function(T value) onData) {
    _subs.add(stream.listen(
      (value) {
        onData(value);
        notifyListeners();
      },
      onError: (Object e) {
        if (e is FirebaseException && e.code == 'permission-denied') return;
        debugPrint('Firestore dinleme hatası: $e');
      },
    ));
  }

  void _listenChannel(String convId, String channel) {
    _listen(HzFirebase.messages(channel).orderBy('createdAt').limitToLast(200).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      final c = conversations.firstWhere((c) => c.id == convId);
      c.messages = [
        for (final d in q.docs)
          ChatMessage(
            d.id,
            _isMine(d.data()) ? 'Sen' : ((d.data()['sender'] as String?) ?? ''),
            (d.data()['text'] as String?) ?? '',
            hzTime(d.data()['createdAt']),
            _isMine(d.data()),
          ),
      ];
      c.time = c.messages.isEmpty ? '' : c.messages.last.time;
      _rawMessages[convId] = q.docs.map((d) => d.data()).toList();
      _recountUnread();
    });
  }

  final Map<String, List<Map<String, dynamic>>> _rawMessages = {};

  bool _isMine(Map<String, dynamic> m) => m['fromUser'] == true && m['uid'] == uid;

  String _channelOf(String convId) => switch (convId) {
        'c1' => HzFirebase.familyChannel(uid ?? ''),
        'c2' => HzFirebase.afadChannel,
        _ => HzFirebase.volunteerChannel(uid ?? ''),
      };

  void _recountUnread() {
    for (final c in conversations) {
      final read = _lastRead[_channelOf(c.id)];
      final raw = _rawMessages[c.id] ?? const [];
      c.unread = c.id == openChatId
          ? 0
          : raw.where((m) {
              if (_isMine(m)) return false;
              final t = m['createdAt'];
              if (t is! Timestamp) return false;
              return read == null || t.compareTo(read) > 0;
            }).length;
    }
  }

  void _updateConversationMeta() {
    final family = conversations.firstWhere((c) => c.id == 'c1');
    family.name = surname.isEmpty ? 'Ailem' : '$surname Ailesi';
    final names = familyMembers.map((m) => m.name.split(' ').first).where((n) => n.isNotEmpty).toList();
    family.subtitle = names.isEmpty ? 'Aile sohbeti • Profilinden aileni ekle' : '${names.join(', ')} ve sen';
  }

  static Timestamp _ts(Object? v) => v is Timestamp ? v : Timestamp.now();

  List<SupplyRequest> _requestsFrom(QuerySnapshot<Map<String, dynamic>> q) {
    final docs = q.docs.toList()
      ..sort((a, b) => _ts(b.data()['createdAt']).compareTo(_ts(a.data()['createdAt'])));
    return [
      for (final d in docs)
        SupplyRequest(
          (d.data()['code'] as String?) ?? 'REQ',
          (d.data()['items'] as String?) ?? '',
          (d.data()['statusIndex'] as int?) ?? 0,
          hzTime(d.data()['createdAt']),
          docId: d.id,
          person: (d.data()['person'] as String?) ?? '',
        ),
    ];
  }

  VolunteerApplication _applicationFrom(DocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data() ?? {};
    return VolunteerApplication(
      d.id,
      (data['name'] as String?) ?? '',
      (data['role'] as String?) ?? '',
      List<String>.from((data['skills'] as List?) ?? const []),
      data['document'] as String?,
      hzTime(data['createdAt']),
    )
      ..status = (data['status'] as int?) ?? 0
      ..createdAt = _ts(data['createdAt']).toDate();
  }

  /// Oturum kapanınca dinlemeleri durdurur ve verileri temizler.
  void detach() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _adminAttached = false;
    uid = null;
    isAdmin = false;
    userName = '';
    bloodType = '';
    allergies = '';
    medication = '';
    _lastRead = {};
    _rawMessages.clear();
    for (final i in bagItems) {
      i.checked = false;
    }
    simulationDone = false;
    isSafeReported = false;
    safeTime = '';
    _safeReportId = null;
    myApplication = null;
    submittedRequests = [];
    hazards = [];
    familyMembers = [];
    reports = [];
    applications = [];
    adminRequests = [];
    for (final c in conversations) {
      c.messages = [];
      c.unread = 0;
      c.time = '';
    }
    activeTab = 'once';
    subScreen = null;
    openChatId = null;
    activeFirstAid = null;
    responderDispatched = null;
  }

  Future<void> signOut() async {
    detach();
    notifyListeners();
    await HzFirebase.signOut();
  }

  // ---------------------------------------------------------------- gezinme

  void handleTabChange(String tabId) => _set(() {
        activeTab = tabId;
        subScreen = null;
        activeFirstAid = null;
        openChatId = null;
      });

  void setSubScreen(String? screen) => _set(() => subScreen = screen);

  void setDisaster(String id) => _set(() => disasterType = id);

  // ---------------------------------------------------------------- acil

  void toggleWhistle() {
    if (whistleActive) {
      Whistle.stop();
      _set(() => whistleActive = false);
      return;
    }
    if (!Whistle.start()) {
      showToast('Tarayıcı ses desteğini açamadı.');
      return;
    }
    _set(() => whistleActive = true);
    showToast('Acil durum düdüğü aktif (2950 Hz)');
  }

  void setSosOpen(bool open) => _set(() => sosOpen = open);
  void setTriage(EmergencyAction? action) => _set(() => triageModal = action);
  void setFlashlight(bool on) => _set(() => flashlightActive = on);

  Map<String, dynamic> _reportBase(String kind, String title, String sub, bool urgent) => {
        'uid': uid,
        'kind': kind,
        'title': title,
        'sub': sub,
        'person': userName,
        'detail': 'Kan grubu $bloodLabel',
        'location': '$city • konum paylaşıldı',
        'urgent': urgent,
        'status': 0,
        'createdAt': FieldValue.serverTimestamp(),
      };

  Future<void> handleToggleSafe() async {
    final me = uid;
    if (isSafeReported) {
      final ok = await _write(() async {
        final id = _safeReportId;
        if (id != null) await HzFirebase.reports.doc(id).delete();
        await HzFirebase.userDoc(me!).update({
          'safe': {'reported': false, 'time': ''},
        });
      });
      if (ok) showToast('Güvende bildirimi geri alındı.');
    } else {
      final time = nowClock();
      final ok = await _write(() async {
        final ref = await HzFirebase.reports.add(
          _reportBase('safe', 'Binadan çıktım, güvendeyim', 'Ailesine ve AFAD\'a iletildi', false),
        );
        await HzFirebase.userDoc(me!).update({
          'safe': {'reported': true, 'time': time, 'reportId': ref.id},
        });
      });
      if (ok) showToast('Güvende olduğun ailene ve AFAD ekiplerine iletildi.');
    }
  }

  /// Sıkıştım / Bina yıkıldı / Yaralıyım / Biri enkaz altında: "Hemen Gönder".
  Future<void> sendTriage() async {
    final t = triageModal;
    if (t == null) return;
    _set(() => triageModal = null);
    final ok = await _write(() => HzFirebase.reports.add(_reportBase(t.id, t.title, t.sub, true)));
    if (ok) showToast('"${t.title}" acil bildirimi GPS konumunla AFAD\'a iletildi.');
  }

  // ---------------------------------------------------------------- çanta

  void toggleBagItem(String id) {
    final item = bagItems.firstWhere((i) => i.id == id);
    _set(() => item.checked = !item.checked);
    _write(() => HzFirebase.userDoc(uid!).update({
          'bagChecked': item.checked ? FieldValue.arrayUnion([id]) : FieldValue.arrayRemove([id]),
        }));
  }

  void setBagFilter(String f) => _set(() => bagFilter = f);

  // ---------------------------------------------------------------- simülasyon

  void resetSimulation() {
    simIndex = 0;
    simSelected = null;
  }

  void closeSimulation() => _set(() {
        subScreen = null;
        resetSimulation();
      });

  void pickSimOption(String id) => _set(() => simSelected = id);

  void nextSimStep() {
    if (simIndex < simulationSteps.length - 1) {
      _set(() {
        simIndex++;
        simSelected = null;
      });
    } else {
      _set(() {
        simulationDone = true;
        subScreen = null;
        resetSimulation();
      });
      _write(() => HzFirebase.userDoc(uid!).update({'simulationDone': true}));
      showToast('Simülasyon tamamlandı! Hazırlık skorun güncellendi.');
    }
  }

  // ---------------------------------------------------------------- gönüllü

  void toggleSkill(String skill) => _set(() {
        if (volunteerSkills.contains(skill)) {
          volunteerSkills.remove(skill);
        } else {
          volunteerSkills.add(skill);
        }
      });

  void uploadVolunteerDoc() {
    _set(() => volunteerDocUploaded = true);
    showToast('Sertifika dosyası yüklendi (Demo).');
  }

  Future<void> registerVolunteer() async {
    _set(() => subScreen = null);
    final ok = await _write(() => HzFirebase.applications.doc(uid).set({
          'uid': uid,
          'name': userName,
          'role': 'Hazır kullanıcısı • $city',
          'skills': List.of(volunteerSkills),
          'document': volunteerDocUploaded ? 'İlk_Yardim_Sertifikasi.pdf' : null,
          'status': 0,
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) showToast('Gönüllü müdahaleci başvurun alındı! Teşekkürler $firstName.');
  }

  // ---------------------------------------------------------------- müdahaleci

  void selectReason(String id) => _set(() => selectedReason = id);

  void dispatchResponder() {
    _set(() => responderDispatched = volunteersNearby.first);
    showToast('En yakın müdahaleci Ayşe K. çağrını kabul etti!');
  }

  void cancelResponder() => _set(() => responderDispatched = null);

  void messageResponder() {
    _set(() {
      activeTab = 'mesajlar';
      subScreen = null;
    });
    openChat('c3');
  }

  // ---------------------------------------------------------------- ilk yardım

  void openFirstAid(FirstAidTopic? topic) => _set(() => activeFirstAid = topic);

  void callVolunteerFromFirstAid() => _set(() {
        activeFirstAid = null;
        subScreen = 'nearestResponder';
      });

  // ---------------------------------------------------------------- ihtiyaç

  int get supplyTotal => supplyCart.values.where((q) => q > 0).fold(0, (a, b) => a + b);

  void adjustQty(String id, int delta) => _set(() {
        supplyCart[id] = max(0, (supplyCart[id] ?? 0) + delta);
      });

  Future<void> submitNeeds() async {
    if (supplyTotal == 0) return;
    final summary = supplyCart.entries
        .where((e) => e.value > 0)
        .map((e) => '${supplyItems.firstWhere((s) => s.id == e.key).name} (${e.value})')
        .join(', ');
    final ok = await _write(() => HzFirebase.requests.add({
          'uid': uid,
          'person': userName,
          'code': 'REQ-${410 + Random().nextInt(500)}',
          'items': summary,
          'statusIndex': 0,
          'location': 'Millet Bahçesi Toplanma Alanı',
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) {
      _set(supplyCart.clear);
      showToast('İhtiyaç talebin AFAD lojistik ekibine iletildi.');
    }
  }

  void advanceRequest(SupplyRequest req) {
    final next = min(3, req.statusIndex + 1);
    _set(() => req.statusIndex = next);
    _write(() => HzFirebase.requests.doc(req.docId).update({'statusIndex': next}));
  }

  // ---------------------------------------------------------------- yakınımdakiler / tehlike

  void setNearbyCat(String c) => _set(() => nearbyCat = c);

  Future<void> quickHazard(String label) async {
    final ok = await _write(() => HzFirebase.hazards.add({
          'uid': uid,
          'title': label,
          'location': 'Mevcut konumun yakınında',
          'distance': '30 m',
          'high': true,
          'status': 0,
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) showToast('"$label" çevrendeki kullanıcılara ve AFAD\'a bildirildi.');
  }

  // ---------------------------------------------------------------- mesajlar

  void openChat(String chatId) {
    _set(() {
      openChatId = chatId;
      for (final c in conversations) {
        if (c.id == chatId) c.unread = 0;
      }
    });
    final me = uid;
    if (me != null) {
      HzFirebase.userDoc(me).update({'lastRead.${_channelOf(chatId)}': FieldValue.serverTimestamp()}).catchError((_) {});
    }
  }

  void closeChat() {
    final id = openChatId;
    _set(() => openChatId = null);
    final me = uid;
    if (me != null && id != null) {
      HzFirebase.userDoc(me).update({'lastRead.${_channelOf(id)}': FieldValue.serverTimestamp()}).catchError((_) {});
    }
  }

  Future<void> sendMessage([String? quickText]) async {
    final content = (quickText ?? chatDraft.text).trim();
    final chat = openChatId;
    if (content.isEmpty || chat == null) return;
    if (chat == 'c2' && !isAdmin) {
      showToast('Bu kanal yalnızca AFAD duyuruları içindir.');
      return;
    }
    chatDraft.clear();
    await _write(() => HzFirebase.messages(_channelOf(chat)).add({
          'uid': uid,
          'fromUser': true,
          'sender': userName,
          'text': content,
          'createdAt': FieldValue.serverTimestamp(),
        }));
  }

  // ---------------------------------------------------------------- profil

  Future<void> addFamilyMember() async {
    final name = newMemberName.text.trim();
    if (name.isEmpty) return;
    newMemberName.clear();
    final ok = await _write(() => HzFirebase.family(uid!).add({
          'name': name,
          'relation': 'Aile Üyesi',
          'blood': 'Bilinmiyor',
          'note': 'Yeni eklendi',
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) showToast('Hane kaydına yeni kişi eklendi.');
  }

  // ---------------------------------------------------------------- yetkili paneli

  int get newUrgentCount => reports.where((r) => r.urgent && r.status == 0).length;
  int get pendingApplications => applications.where((a) => a.status == 0).length;
  int get openRequests => adminRequests.where((r) => r.statusIndex < requestStages.length - 1).length;
  int get newHazards => hazards.where((h) => h.status == 0).length;

  Future<void> setReportStatus(EmergencyReport r, int status, String message) async {
    final ok = await _write(() => HzFirebase.reports.doc(r.id).update({'status': status}));
    if (ok) showToast(message);
  }

  Future<void> setApplicationStatus(VolunteerApplication a, int status) async {
    final ok = await _write(() => HzFirebase.applications.doc(a.id).update({'status': status}));
    if (ok) showToast(status == 1 ? '${a.name} gönüllü olarak onaylandı.' : '${a.name} başvurusu reddedildi.');
  }

  Future<void> setHazardStatus(Hazard h, int status) async {
    final ok = await _write(() => HzFirebase.hazards.doc(h.id).update({'status': status}));
    if (ok) showToast(status == 1 ? '"${h.title}" doğrulandı.' : '"${h.title}" kapatıldı.');
  }

  /// Duyuru, vatandaşların "AFAD Bölge Bilgilendirme" kanalına düşer.
  Future<bool> sendAnnouncement(String text) async {
    final content = text.trim();
    if (content.isEmpty) return false;
    final ok = await _write(() => HzFirebase.messages(HzFirebase.afadChannel).add({
          'uid': uid,
          'fromUser': false,
          'sender': 'AFAD',
          'text': content,
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) showToast('Duyuru Sakarya / Adapazarı kanalına gönderildi.');
    return ok;
  }

  @override
  void dispose() {
    Whistle.stop();
    _toastTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    firstAidQuery.dispose();
    responderNote.dispose();
    chatDraft.dispose();
    newMemberName.dispose();
    super.dispose();
  }
}

class HzScope extends InheritedNotifier<HzState> {
  const HzScope({super.key, required HzState super.notifier, required super.child});

  static HzState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HzScope>()!.notifier!;
}
