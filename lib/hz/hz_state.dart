import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:url_launcher/url_launcher.dart';

import 'hz_data.dart';
import 'hz_firebase.dart';
import 'hz_geo.dart';
import 'hz_map_data.dart';
import 'hz_mesh.dart';
import 'whistle.dart';

part 'hz_map_state.dart';

/// AFAD kanalındaki bir duyuru (yetkili paneli için ayrıntılı).
class Announcement {
  const Announcement(this.id, this.text, this.time, this.level, this.at);

  final String id;
  final String text;
  final String time;
  final String level;
  final DateTime at;
}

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
  String phone = '';
  String city = 'Sakarya, Adapazarı';
  String bloodType = '';
  String allergies = '';
  String medication = '';

  /// Ev adresi (acil bildirimlerde yetkiliye gider).
  String homeAddress = '';
  Map<String, Timestamp> _lastRead = {};

  String get firstName {
    final parts = userName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Kullanıcı' : parts.first;
  }

  String get initials => initialsOf(userName);

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  String get bloodLabel => bloodType.isEmpty ? '—' : bloodType;

  // Kullanıcı durumu
  final List<BagItem> bagItems = initialBagItems();
  /// Tamamlanan simülasyonlar (deprem, yangin).
  Set<String> simsDone = {};

  /// Seçili afet türünün simülasyonu.
  List<SimStep> get simSteps => simulationFor(disasterType) ?? simulationSteps;
  bool get hasSimulation => simulationFor(disasterType) != null;

  /// Seçili afet türünün simülasyonu tamamlandı mı (sel için deprem).
  bool get simulationDone => simsDone.contains(hasSimulation ? disasterType : 'deprem');
  bool get familyProfileDone => familyMembers.isNotEmpty;
  bool isSafeReported = false;
  String safeTime = '';
  String? _safeReportId;

  // Alt ekran durumları
  FirstAidTopic? activeFirstAid;
  final TextEditingController firstAidQuery = TextEditingController();
  String selectedReason = 'r1';
  final TextEditingController responderNote = TextEditingController();

  final List<String> volunteerSkills = ['İlk yardım', 'KPR'];
  String volunteerDocType = '';
  String volunteerDocNumber = '';
  bool get volunteerDocUploaded => volunteerDocType.isNotEmpty;
  VolunteerApplication? myApplication;
  bool get isVolunteerRegistered => myApplication != null && myApplication!.status != 2;
  bool get isApprovedVolunteer => myApplication?.status == 1;

  final Map<String, int> supplyCart = {};
  List<SupplyRequest> submittedRequests = [];

  List<VolunteerProfile> volunteers = [];

  /// Harita, olay bildirimi, rota, koridor, araç ve eşleştirme.
  late final HzMap map = HzMap(this);

  /// İnternetsiz (Bluetooth) mesajlaşma.
  late final HzMesh mesh = HzMesh(
    nickName: () => userName,
    toast: showToast,
    myPoint: () => map.myPoint,
  )..addListener(notifyListeners);

  final Map<String, int> _myRequestStatus = {};
  bool _myRequestsLoaded = false;

  /// Kullanıcının kendi bildirimleri (gönüllü çağrısının durumu için).
  List<EmergencyReport> myReports = [];
  EmergencyReport? get myHelpCall {
    for (final r in myReports) {
      if (r.kind == 'help' && r.status < 2) return r;
    }
    return null;
  }

  // AFAD duyuru kanalı
  final List<Conversation> conversations = [
    Conversation(
      id: 'c2',
      name: 'AFAD Bölge Bilgilendirme',
      subtitle: 'Resmi Duyuru • Sakarya / Adapazarı',
      time: '',
      unread: 0,
      avatar: null,
      messages: [],
    ),
  ];
  Conversation get afad => conversations.first;
  List<Announcement> announcements = [];
  List<Map<String, dynamic>> _afadRaw = [];
  String? openChatId;

  // Telefonla birebir sohbetler
  List<DmChat> dmChats = [];
  String? openDmId;
  List<ChatMessage> dmMessages = [];
  StreamSubscription<dynamic>? _dmSub;
  final TextEditingController chatDraft = TextEditingController();
  DmChat? get openDm {
    for (final c in dmChats) {
      if (c.id == openDmId) return c;
    }
    return null;
  }

  // Aile
  List<FamilyMember> familyMembers = [];
  final TextEditingController newMemberName = TextEditingController();
  final TextEditingController newMemberPhone = TextEditingController();
  final TextEditingController newMemberAddress = TextEditingController();
  final TextEditingController familyCode = TextEditingController();

  /// Kodu gönderilmiş, doğrulama bekleyen aile üyesi.
  PendingFamily? pendingFamily;
  bool familyBusy = false;
  Map<String, ContactStatus> familyStatus = {};
  StreamSubscription<dynamic>? _familyStatusSub;
  String _familyPhonesKey = '';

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

  // Onaylı gönüllüye düşen yardım çağrıları
  List<EmergencyReport> helpCalls = [];
  StreamSubscription<dynamic>? _helpSub;
  final Set<String> _seenHelp = {};
  bool _helpLoaded = false;
  final Map<String, String> _myAssigned = {};
  bool _myReportsLoaded = false;

  /// Bekleyen (kimsenin almadığı) çağrılar.
  List<EmergencyReport> get openHelpCalls =>
      helpCalls.where((r) => r.status == 0 && r.uid != uid).toList();

  /// Bu gönüllünün kabul ettiği, sürmekte olan çağrılar.
  List<EmergencyReport> get myAcceptedCalls =>
      helpCalls.where((r) => r.status == 1 && r.assignedUid == uid).toList();

  // Yetkili paneli
  final Set<String> _seenAdminReports = {};
  bool _adminReportsLoaded = false;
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
  int get dmUnread => dmChats.fold(0, (sum, c) => sum + c.unread);
  int get unreadTotal => afad.unread + dmUnread;
  DisasterContext get contextInfo => disasterContexts.firstWhere((d) => d.id == disasterType);

  /// Görünüm değişince kaydırma başa döner.
  String get viewKey => '$activeTab|$subScreen|$openChatId|$openDmId|${activeFirstAid?.id}';

  bool get signedIn => uid != null;

  /// Belli bir beceriye sahip onaylı gönüllü sayısı.
  int volunteersWithSkill(String skill) =>
      volunteers.where((v) => v.skills.any((s) => s.toLowerCase() == skill.toLowerCase())).length;

  // ---------------------------------------------------------------- yardımcı

  static String nowClock() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  void _set(VoidCallback change) {
    change();
    notifyListeners();
  }

  void showToast(String message, {int ms = 3200}) {
    _toastTimer?.cancel();
    _set(() => toastMsg = message);
    _toastTimer = Timer(Duration(milliseconds: ms), () {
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

  /// Telefonun arama ekranını açar (aramayı kullanıcı başlatır).
  Future<void> dial(String number) async {
    final digits = number.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.isEmpty) return;
    final ok = await launchUrl(Uri(scheme: 'tel', path: digits));
    if (!ok) showToast('Bu cihazda arama açılamadı. Numara: $number');
  }

  Future<void> call112() => dial('112');

  static Timestamp _ts(Object? v) => v is Timestamp ? v : Timestamp.now();
  static String _str(Map<String, dynamic> d, String k, [String fallback = '']) => (d[k] as String?) ?? fallback;
  static int _int(Map<String, dynamic> d, String k) => (d[k] as num?)?.toInt() ?? 0;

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
    phone = (user.email ?? '').split('@').first;
    final me = user.uid;

    _listen(HzFirebase.userDoc(me).snapshots(), (DocumentSnapshot<Map<String, dynamic>> snap) {
      final d = snap.data() ?? {};
      userName = _str(d, 'name', userName);
      phone = _str(d, 'phone', phone);
      city = _str(d, 'city', city);
      bloodType = _str(d, 'bloodType');
      allergies = _str(d, 'allergies');
      medication = _str(d, 'medication');
      homeAddress = _str(d, 'address');
      isAdmin = d['isAdmin'] == true;
      simsDone = {
        ...List<String>.from((d['simulationsDone'] as List?) ?? const []),
        if (d['simulationDone'] == true) 'deprem',
      };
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
      _recountAfad();
    });

    _listen(HzFirebase.family(me).snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      final docs = q.docs.toList()
        ..sort((a, b) => _ts(a.data()['createdAt']).compareTo(_ts(b.data()['createdAt'])));
      familyMembers = [
        for (final d in docs)
          FamilyMember(
            d.id,
            _str(d.data(), 'name'),
            _str(d.data(), 'relation', 'Aile Üyesi'),
            _str(d.data(), 'blood', 'Bilinmiyor'),
            _str(d.data(), 'note'),
            _str(d.data(), 'phone'),
            _str(d.data(), 'address'),
            d.data()['verified'] == true,
          ),
      ];
      _watchFamilyStatus();
    });

    _listen(HzFirebase.requests.where('uid', isEqualTo: me).snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      submittedRequests = _requestsFrom(q);
      for (final r in submittedRequests) {
        final before = _myRequestStatus[r.docId];
        if (_myRequestsLoaded && before != null && before != r.statusIndex) {
          _alert(r.statusIndex == 2 && r.matchedName.isNotEmpty
              ? '${r.id}: ${r.matchedName} malzemelerini getiriyor.'
              : '${r.id}: ${requestStages[r.statusIndex.clamp(0, requestStages.length - 1)]}');
        }
        _myRequestStatus[r.docId] = r.statusIndex;
      }
      _myRequestsLoaded = true;
    });

    _listen(HzFirebase.applications.doc(me).snapshots(), (DocumentSnapshot<Map<String, dynamic>> snap) {
      myApplication = snap.exists ? _applicationFrom(snap) : null;
      if (isApprovedVolunteer) {
        _watchHelpCalls();
      } else {
        _stopHelpCalls();
      }
    });

    _listen(HzFirebase.reports.where('uid', isEqualTo: me).snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      myReports = [for (final d in q.docs) _reportFrom(d)]..sort((a, b) => b.at.compareTo(a.at));
      for (final r in myReports) {
        final before = _myAssigned[r.id];
        if (_myReportsLoaded && r.assignedName.isNotEmpty && before != r.assignedName) {
          _alert(r.kind == 'help'
              ? 'Gönüllü yola çıktı: ${r.assignedName}'
              : '"${r.title}" bildirimine ${r.assignedName} yönlendirildi.');
        }
        _myAssigned[r.id] = r.assignedName;
      }
      _myReportsLoaded = true;
    });

    _listen(HzFirebase.volunteers.snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      volunteers = [
        for (final d in q.docs)
          VolunteerProfile(
            d.id,
            _str(d.data(), 'name'),
            _str(d.data(), 'role'),
            _str(d.data(), 'phone'),
            List<String>.from((d.data()['skills'] as List?) ?? const []),
          ),
      ]..sort((a, b) => a.name.compareTo(b.name));
      map.readVolunteerPoints(q);
    });

    _listen(HzFirebase.messages(HzFirebase.afadChannel).orderBy('createdAt').limitToLast(200).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      _afadRaw = q.docs.map((d) => d.data()).toList();
      afad.messages = [
        for (final d in q.docs)
          ChatMessage(d.id, 'AFAD', _str(d.data(), 'text'), hzTime(d.data()['createdAt']), false),
      ];
      afad.time = afad.messages.isEmpty ? '' : afad.messages.last.time;
      announcements = [
        for (final d in q.docs.reversed)
          Announcement(
            d.id,
            _str(d.data(), 'text'),
            hzTime(d.data()['createdAt']),
            _str(d.data(), 'level', 'Bilgi'),
            _ts(d.data()['createdAt']).toDate(),
          ),
      ];
      _recountAfad();
    });

    _listen(HzFirebase.chats.where('members', arrayContains: me).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      dmChats = [for (final d in q.docs) _chatFrom(d)]..sort((a, b) => b.at.compareTo(a.at));
    });

    map.attach(me, admin: false);

    if (admin) _attachAdmin();
    notifyListeners();
  }

  void _attachAdmin() {
    map.attachAdmin();
    _listen(HzFirebase.reports.orderBy('createdAt', descending: true).limit(300).snapshots(),
        (QuerySnapshot<Map<String, dynamic>> q) {
      reports = [for (final d in q.docs) _reportFrom(d)];
      for (final r in reports) {
        if (_adminReportsLoaded && r.urgent && !_seenAdminReports.contains(r.id)) {
          _alert('Yeni ${r.kind == 'help' ? 'gönüllü çağrısı' : 'acil bildirim'}: ${r.person} • ${r.title}');
        }
        _seenAdminReports.add(r.id);
      }
      _adminReportsLoaded = true;
    });
    _listen(HzFirebase.requests.snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      adminRequests = _requestsFrom(q);
    });
    _listen(HzFirebase.applications.snapshots(), (QuerySnapshot<Map<String, dynamic>> q) {
      applications = [for (final d in q.docs) _applicationFrom(d)]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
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

  /// Önemli bir olay: bildirim çubuğu + telefonda titreşim.
  void _alert(String message) {
    showToast(message, ms: 8000);
    HapticFeedback.heavyImpact();
  }

  /// Onaylı gönüllü: gelen yardım çağrılarını canlı dinler.
  void _watchHelpCalls() {
    if (_helpSub != null) return;
    _helpLoaded = false;
    _helpSub = HzFirebase.reports.where('kind', isEqualTo: 'help').snapshots().listen((q) {
      helpCalls = [for (final d in q.docs) _reportFrom(d)]
        ..removeWhere((r) => r.status >= 2)
        ..sort((a, b) => b.at.compareTo(a.at));
      for (final r in helpCalls) {
        if (_helpLoaded && r.status == 0 && r.uid != uid && !_seenHelp.contains(r.id)) {
          _alert('Yardım çağrısı: ${r.title} • ${r.person}');
        }
        _seenHelp.add(r.id);
      }
      _helpLoaded = true;
      notifyListeners();
    }, onError: (Object e) => debugPrint('Çağrılar dinlenemedi: $e'));
  }

  void _stopHelpCalls() {
    _helpSub?.cancel();
    _helpSub = null;
    helpCalls = [];
    _seenHelp.clear();
  }

  /// Gönüllü çağrıyı üstlenir; çağıran kişi ve yetkili anında görür.
  Future<void> acceptHelpCall(EmergencyReport r) async {
    final ok = await _write(() => HzFirebase.reports.doc(r.id).update({
          'status': 1,
          'assignedName': userName,
          'assignedPhone': phone,
          'assignedUid': uid,
          'assignedAt': FieldValue.serverTimestamp(),
        }));
    if (ok) showToast('Çağrıyı üstlendin. ${r.person.isEmpty ? 'Kişi' : r.person} bilgilendirildi.');
  }

  /// Gönüllü, üstlendiği çağrıyı tamamlar.
  Future<void> finishHelpCall(EmergencyReport r) async {
    final ok = await _write(() => HzFirebase.reports.doc(r.id).update({'status': 2}));
    if (ok) showToast('Çağrı tamamlandı olarak kapatıldı. Teşekkürler!');
  }

  void _recountAfad() {
    final read = _lastRead[HzFirebase.afadChannel];
    afad.unread = openChatId == 'c2'
        ? 0
        : _afadRaw.where((m) {
            final t = m['createdAt'];
            if (t is! Timestamp) return false;
            return read == null || t.compareTo(read) > 0;
          }).length;
  }

  /// Aile üyelerinin telefonlarından Akım'daki durumlarını dinler.
  void _watchFamilyStatus() {
    final phones = familyMembers.map((m) => m.phone).where((p) => p.isNotEmpty).toSet().take(30).toList()..sort();
    final key = phones.join(',');
    if (key == _familyPhonesKey) return;
    _familyPhonesKey = key;
    _familyStatusSub?.cancel();
    _familyStatusSub = null;
    familyStatus = {};
    if (phones.isEmpty) return;
    _familyStatusSub = HzFirebase.phones
        .where(FieldPath.documentId, whereIn: phones)
        .snapshots()
        .listen((q) {
      familyStatus = {
        for (final d in q.docs)
          d.id: ContactStatus(
            _str(d.data(), 'uid'),
            _str(d.data(), 'name'),
            d.data()['safe'] == true,
            _str(d.data(), 'safeTime'),
          ),
      };
      notifyListeners();
    }, onError: (Object _) {});
  }

  DmChat _chatFrom(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    final members = List<String>.from((data['members'] as List?) ?? const []);
    final other = members.firstWhere((m) => m != uid, orElse: () => '');
    final names = (data['names'] as Map?) ?? const {};
    final phones = (data['phones'] as Map?) ?? const {};
    final unread = (data['unread'] as Map?) ?? const {};
    return DmChat(
      id: d.id,
      otherUid: other,
      otherName: (names[other] as String?) ?? 'Kullanıcı',
      otherPhone: (phones[other] as String?) ?? '',
      lastText: _str(data, 'lastText'),
      time: hzTime(data['lastAt']),
      at: _ts(data['lastAt']).toDate(),
      unread: d.id == openDmId ? 0 : ((unread[uid] as num?)?.toInt() ?? 0),
    );
  }

  EmergencyReport _reportFrom(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data();
    final kind = _str(data, 'kind');
    return EmergencyReport(
      id: d.id,
      kind: kind,
      title: _str(data, 'title'),
      sub: _str(data, 'sub'),
      person: _str(data, 'person'),
      detail: _str(data, 'detail'),
      location: _str(data, 'location'),
      time: hzTime(data['createdAt']),
      icon: reportIcon(kind),
      urgent: data['urgent'] == true,
      status: _int(data, 'status'),
      uid: _str(data, 'uid'),
      phone: _str(data, 'phone'),
      note: _str(data, 'note'),
      assignedName: _str(data, 'assignedName'),
      assignedPhone: _str(data, 'assignedPhone'),
      assignedUid: _str(data, 'assignedUid'),
      at: _ts(data['createdAt']).toDate(),
    );
  }

  List<SupplyRequest> _requestsFrom(QuerySnapshot<Map<String, dynamic>> q) {
    final docs = q.docs.toList()
      ..sort((a, b) => _ts(b.data()['createdAt']).compareTo(_ts(a.data()['createdAt'])));
    return [
      for (final d in docs)
        SupplyRequest(
          _str(d.data(), 'code', 'REQ'),
          _str(d.data(), 'items'),
          _int(d.data(), 'statusIndex'),
          hzTime(d.data()['createdAt']),
          docId: d.id,
          person: _str(d.data(), 'person'),
          phone: _str(d.data(), 'phone'),
          counts: {
            for (final e in ((d.data()['counts'] as Map?) ?? const {}).entries)
              e.key as String: (e.value as num).toInt(),
          },
          at: _ts(d.data()['createdAt']).toDate(),
          uid: _str(d.data(), 'uid'),
          lat: (d.data()['lat'] as num?)?.toDouble(),
          lng: (d.data()['lng'] as num?)?.toDouble(),
          placeId: _str(d.data(), 'placeId'),
          placeName: _str(d.data(), 'placeName', _str(d.data(), 'location')),
          people: max(1, _int(d.data(), 'people')),
          vulnerable: d.data()['vulnerable'] == true,
          matchedUid: _str(d.data(), 'matchedUid'),
          matchedName: _str(d.data(), 'matchedName'),
          matchedPhone: _str(d.data(), 'matchedPhone'),
        ),
    ];
  }

  VolunteerApplication _applicationFrom(DocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data() ?? {};
    return VolunteerApplication(
      d.id,
      _str(data, 'name'),
      _str(data, 'role'),
      List<String>.from((data['skills'] as List?) ?? const []),
      data['document'] as String?,
      hzTime(data['createdAt']),
      phone: _str(data, 'phone'),
      docType: _str(data, 'docType'),
      docNumber: _str(data, 'docNumber'),
    )
      ..status = _int(data, 'status')
      ..createdAt = _ts(data['createdAt']).toDate();
  }

  /// Oturum kapanınca dinlemeleri durdurur ve verileri temizler.
  void detach() {
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _dmSub?.cancel();
    _dmSub = null;
    _familyStatusSub?.cancel();
    _familyStatusSub = null;
    _familyPhonesKey = '';
    _stopHelpCalls();
    _myAssigned.clear();
    _myReportsLoaded = false;
    _seenAdminReports.clear();
    _adminReportsLoaded = false;
    _myRequestStatus.clear();
    _myRequestsLoaded = false;
    map.detach();
    mesh.stop();
    _adminAttached = false;
    uid = null;
    isAdmin = false;
    userName = '';
    phone = '';
    bloodType = '';
    allergies = '';
    medication = '';
    _lastRead = {};
    _afadRaw = [];
    for (final i in bagItems) {
      i.checked = false;
    }
    simsDone = {};
    isSafeReported = false;
    safeTime = '';
    _safeReportId = null;
    myApplication = null;
    myReports = [];
    submittedRequests = [];
    volunteers = [];
    familyMembers = [];
    familyStatus = {};
    reports = [];
    applications = [];
    adminRequests = [];
    announcements = [];
    dmChats = [];
    dmMessages = [];
    openDmId = null;
    afad.messages = [];
    afad.unread = 0;
    afad.time = '';
    activeTab = 'once';
    subScreen = null;
    openChatId = null;
    activeFirstAid = null;
  }

  Future<void> signOut() async {
    detach();
    notifyListeners();
    await HzFirebase.signOut();
  }

  // ---------------------------------------------------------------- gezinme

  void handleTabChange(String tabId) {
    _set(() {
      activeTab = tabId;
      subScreen = null;
      activeFirstAid = null;
      openChatId = null;
    });
    if (openDmId != null) closeDm();
  }

  void setSubScreen(String? screen) => _set(() => subScreen = screen);

  void setDisaster(String id) => _set(() => disasterType = id);

  // ---------------------------------------------------------------- acil

  Future<void> toggleWhistle() async {
    if (whistleActive) {
      await Whistle.stop();
      _set(() => whistleActive = false);
      return;
    }
    _set(() => whistleActive = true);
    if (!await Whistle.start()) {
      _set(() => whistleActive = false);
      showToast('Bu cihazda düdük sesi çalınamadı. Telefonun ses seviyesini kontrol et.');
      return;
    }
    showToast('Acil düdük çalıyor (3 kısa ötüş). Telefonun sesini sonuna kadar aç.');
  }

  void setSosOpen(bool open) => _set(() => sosOpen = open);
  void setTriage(EmergencyAction? action) => _set(() => triageModal = action);
  void setFlashlight(bool on) => _set(() => flashlightActive = on);

  Map<String, dynamic> _reportBase(String kind, String title, String sub, bool urgent, {String note = ''}) => {
        'uid': uid,
        'kind': kind,
        'title': title,
        'sub': sub,
        'note': note,
        'person': userName,
        'phone': phone,
        'detail': 'Kan grubu $bloodLabel',
        'location': homeAddress.isNotEmpty ? homeAddress : city,
        'address': homeAddress,
        'urgent': urgent,
        'status': 0,
        'assignedName': '',
        'assignedPhone': '',
        'assignedUid': '',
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
        if (phone.isNotEmpty) {
          await HzFirebase.phones.doc(phone).set({'safe': false, 'safeTime': '', 'uid': me}, SetOptions(merge: true));
        }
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
        if (phone.isNotEmpty) {
          await HzFirebase.phones.doc(phone).set({'safe': true, 'safeTime': time, 'uid': me}, SetOptions(merge: true));
        }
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
    if (ok) showToast('"${t.title}" acil bildirimi konumunla AFAD\'a iletildi.');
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
    if (simIndex < simSteps.length - 1) {
      _set(() {
        simIndex++;
        simSelected = null;
      });
    } else {
      final done = hasSimulation ? disasterType : 'deprem';
      _set(() {
        simsDone = {...simsDone, done};
        subScreen = null;
        resetSimulation();
      });
      _write(() => HzFirebase.userDoc(uid!).update({
            'simulationsDone': FieldValue.arrayUnion([done]),
            if (done == 'deprem') 'simulationDone': true,
          }));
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

  void setVolunteerDocument(String type, String number) => _set(() {
        volunteerDocType = type;
        volunteerDocNumber = number.trim();
      });

  Future<void> registerVolunteer() async {
    if (volunteerSkills.isEmpty) {
      showToast('En az bir beceri seç.');
      return;
    }
    _set(() => subScreen = null);
    final ok = await _write(() => HzFirebase.applications.doc(uid).set({
          'uid': uid,
          'name': userName,
          'phone': phone,
          'role': 'Gönüllü • $city',
          'skills': List.of(volunteerSkills),
          'docType': volunteerDocType,
          'docNumber': volunteerDocNumber,
          'document': volunteerDocUploaded ? '$volunteerDocType belgesi' : null,
          'status': 0,
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) showToast('Başvurun yetkiliye iletildi. Onaylanınca gönüllü listesinde görüneceksin.');
  }

  // ---------------------------------------------------------------- gönüllü çağrısı

  void selectReason(String id) => _set(() => selectedReason = id);

  /// En yakın müdahaleci çağrısı: yetkili panelinde görünür, yetkili gönüllü atar.
  Future<void> dispatchResponder() async {
    final reason = responderReasons.firstWhere((r) => r.id == selectedReason);
    final note = responderNote.text.trim();
    final ok = await _write(() => HzFirebase.reports.add(
          _reportBase('help', reason.title, 'Gönüllü çağrısı • ${reason.skill}', true, note: note),
        ));
    if (ok) {
      responderNote.clear();
      showToast('Çağrın yetkiliye iletildi. Gönüllü atanınca burada göreceksin.');
    }
  }

  Future<void> cancelHelpCall() async {
    final call = myHelpCall;
    if (call == null) return;
    final ok = await _write(() => HzFirebase.reports.doc(call.id).delete());
    if (ok) showToast('Çağrın iptal edildi.');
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

  bool _sendingNeeds = false;
  bool get sendingNeeds => _sendingNeeds;

  Future<void> submitNeeds() async {
    if (supplyTotal == 0) return;
    final chosen = supplyCart.entries.where((e) => e.value > 0).toList();
    final summary =
        chosen.map((e) => '${supplyItems.firstWhere((s) => s.id == e.key).name} (${e.value})').join(', ');
    if (_sendingNeeds) return;
    _sendingNeeds = true;
    notifyListeners();
    final target = await map.needTarget();
    final ok = await _write(() => HzFirebase.requests.add({
          'uid': uid,
          'person': userName,
          'phone': phone,
          'code': 'REQ-${100 + Random().nextInt(900)}',
          'items': summary,
          'counts': {for (final e in chosen) supplyItems.firstWhere((s) => s.id == e.key).name: e.value},
          'statusIndex': 0,
          'location': target.name,
          'placeId': target.placeId,
          'placeName': target.name,
          'lat': target.point?.latitude,
          'lng': target.point?.longitude,
          'people': map.needPeople,
          'vulnerable': map.needVulnerable,
          'matchedUid': '',
          'matchedName': '',
          'matchedPhone': '',
          'createdAt': FieldValue.serverTimestamp(),
        }));
    _sendingNeeds = false;
    if (ok) {
      _set(supplyCart.clear);
      showToast(target.point == null
          ? 'Talebin iletildi. Konumun alınamadı; ekip seni telefonla arayacak.'
          : 'İhtiyaç talebin AFAD lojistik ekibine iletildi (${target.name}).');
    } else {
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- yakınımdakiler / tehlike

  void setNearbyCat(String c) => _set(() => nearbyCat = c);

  // ---------------------------------------------------------------- AFAD kanalı

  void openChat(String chatId) {
    _set(() {
      openChatId = chatId;
      afad.unread = 0;
    });
    _markAfadRead();
  }

  void closeChat() {
    _set(() => openChatId = null);
    _markAfadRead();
  }

  void _markAfadRead() {
    final me = uid;
    if (me == null) return;
    HzFirebase.userDoc(me)
        .update({'lastRead.${HzFirebase.afadChannel}': FieldValue.serverTimestamp()})
        .catchError((Object _) {});
  }

  // ---------------------------------------------------------------- telefonla mesajlaşma

  /// Telefon numarasıyla kayıtlı kullanıcıyı bulur ve sohbeti açar.
  /// Hata varsa açıklamasını döner.
  Future<String?> startDmByPhone(String raw) async {
    final me = uid;
    if (me == null) return 'Mesaj göndermek için giriş yapmalısın.';
    final target = HzFirebase.normalizePhone(raw);
    if (target.length != 12) return 'Geçerli bir telefon numarası yaz (05xx xxx xx xx).';
    if (target == phone) return 'Kendi numarana mesaj gönderemezsin.';
    try {
      DocumentSnapshot<Map<String, dynamic>>? snap;
      for (final candidate in HzFirebase.phoneCandidates(raw)) {
        final s = await HzFirebase.phones.doc(candidate).get();
        if (s.exists && s.data()?['uid'] != null) {
          snap = s;
          break;
        }
      }
      final other = snap?.data()?['uid'] as String?;
      if (snap == null || other == null) return 'Bu numarayla Akım\'a kayıtlı biri yok.';
      if (other == me) return 'Kendi numarana mesaj gönderemezsin.';
      final otherName = (snap.data()?['name'] as String?) ?? 'Kullanıcı';
      final id = HzFirebase.chatId(me, other);
      await HzFirebase.chats.doc(id).set({
        'members': [me, other]..sort(),
        'names': {me: userName, other: otherName},
        'phones': {me: phone, other: target},
      }, SetOptions(merge: true));
      openDmById(id, otherUid: other, otherName: otherName, otherPhone: target);
      return null;
    } on FirebaseException catch (e) {
      return e.code == 'permission-denied'
          ? 'Firestore kuralları izin vermiyor (kurallar güncel mi?).'
          : 'Bağlantı hatası, tekrar dene.';
    }
  }

  void openDmById(String id, {String otherUid = '', String otherName = '', String otherPhone = ''}) {
    _dmSub?.cancel();
    if (!dmChats.any((c) => c.id == id)) {
      dmChats = [
        DmChat(
          id: id,
          otherUid: otherUid,
          otherName: otherName,
          otherPhone: otherPhone,
          lastText: '',
          time: '',
          at: DateTime.now(),
          unread: 0,
        ),
        ...dmChats,
      ];
    }
    _set(() {
      openDmId = id;
      dmMessages = [];
    });
    _dmSub = HzFirebase.chatMessages(id).orderBy('createdAt').limitToLast(300).snapshots().listen((q) {
      dmMessages = [
        for (final d in q.docs)
          ChatMessage(
            d.id,
            d.data()['uid'] == uid ? 'Sen' : (openDm?.otherName ?? ''),
            _str(d.data(), 'text'),
            hzTime(d.data()['createdAt']),
            d.data()['uid'] == uid,
          ),
      ];
      notifyListeners();
    }, onError: (Object _) {});
    _markDmRead(id);
  }

  void _markDmRead(String id) {
    final me = uid;
    if (me == null) return;
    HzFirebase.chats.doc(id).update({'unread.$me': 0}).catchError((Object _) {});
  }

  void closeDm() {
    final id = openDmId;
    _dmSub?.cancel();
    _dmSub = null;
    _set(() {
      openDmId = null;
      dmMessages = [];
    });
    if (id != null) _markDmRead(id);
  }

  Future<void> sendDm([String? quickText]) async {
    final chat = openDm;
    final me = uid;
    final content = (quickText ?? chatDraft.text).trim();
    if (chat == null || me == null || content.isEmpty) return;
    chatDraft.clear();
    await _write(() async {
      final batch = HzFirebase.db.batch();
      batch.set(HzFirebase.chatMessages(chat.id).doc(), {
        'uid': me,
        'text': content,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(HzFirebase.chats.doc(chat.id), {
        'lastText': content,
        'lastAt': FieldValue.serverTimestamp(),
        'lastSender': me,
        'unread.${chat.otherUid}': FieldValue.increment(1),
      });
      await batch.commit();
    });
  }

  /// Mesajlar ekranındaki hızlı yanıtlar ve yazı kutusu.
  Future<void> sendMessage([String? quickText]) async {
    if (openDmId != null) return sendDm(quickText);
    showToast('Bu kanal yalnızca AFAD duyuruları içindir.');
  }

  // ---------------------------------------------------------------- profil

  /// Telefonsuz kişi (çocuk, evcil hayvan) doğrudan eklenir. Telefon yazıldıysa
  /// kişinin Akım mesaj kutusuna 6 haneli kod gönderilir; kod girilince eklenir.
  Future<void> addFamilyMember() async {
    final me = uid;
    if (me == null || familyBusy) return;
    final name = newMemberName.text.trim();
    if (name.isEmpty) {
      showToast('Adını yaz.');
      return;
    }
    final address = newMemberAddress.text.trim();
    final rawPhone = newMemberPhone.text.trim();
    if (rawPhone.isEmpty) {
      final ok = await _write(() => HzFirebase.family(me).add({
            'name': name,
            'relation': 'Aile Üyesi',
            'blood': 'Bilinmiyor',
            'note': 'Telefon eklenmedi',
            'phone': '',
            'address': address,
            'verified': false,
            'createdAt': FieldValue.serverTimestamp(),
          }));
      if (ok) {
        newMemberName.clear();
        newMemberAddress.clear();
        showToast('$name hane kaydına eklendi.');
      }
      return;
    }
    final memberPhone = HzFirebase.normalizePhone(rawPhone);
    if (memberPhone.length != 12) {
      showToast('Telefon numarası geçersiz (05xx xxx xx xx).');
      return;
    }
    if (memberPhone == phone) {
      showToast('Kendi numaranı aile üyesi olarak ekleyemezsin.');
      return;
    }
    if (familyMembers.any((m) => m.phone == memberPhone)) {
      showToast('Bu numara zaten aile kaydında.');
      return;
    }
    _set(() => familyBusy = true);
    try {
      String? otherUid;
      var otherName = name;
      for (final candidate in HzFirebase.phoneCandidates(rawPhone)) {
        final snap = await HzFirebase.phones.doc(candidate).get();
        final u = snap.data()?['uid'] as String?;
        if (snap.exists && u != null) {
          otherUid = u;
          otherName = (snap.data()?['name'] as String?) ?? name;
          break;
        }
      }
      if (otherUid == null) {
        showToast('Bu numara Akım\'a kayıtlı değil. Doğrulama kodu uygulama içinden gider; '
            'kişi önce Akım\'a kayıt olmalı. İstersen telefon yazmadan ekleyebilirsin.');
        return;
      }
      final code = (100000 + Random.secure().nextInt(900000)).toString();
      final sent = await _sendInboxMessage(
        toUid: otherUid,
        toName: otherName,
        toPhone: memberPhone,
        text: '$userName seni Akım\'da aile üyesi olarak eklemek istiyor. Doğrulama kodun: $code\n'
            'Kabul ediyorsan bu kodu yalnızca $userName ile paylaş. Tanımıyorsan kimseye verme.',
      );
      if (!sent) return;
      pendingFamily = PendingFamily(
        name: name,
        phone: memberPhone,
        address: address,
        otherUid: otherUid,
        otherName: otherName,
        code: code,
      );
      familyCode.clear();
      showToast('Doğrulama kodu $otherName adlı kişinin Akım mesaj kutusuna gönderildi.');
    } on FirebaseException catch (e) {
      showToast(e.code == 'permission-denied'
          ? 'Firestore kuralları izin vermiyor (kurallar güncel mi?).'
          : 'Bağlantı hatası, tekrar dene.');
    } finally {
      _set(() => familyBusy = false);
    }
  }

  /// Aile üyesinin söylediği kodu kontrol eder.
  Future<void> verifyFamilyCode() async {
    final p = pendingFamily;
    final me = uid;
    if (p == null || me == null || familyBusy) return;
    final entered = familyCode.text.replaceAll(RegExp(r'\D'), '');
    if (entered.length != 6) {
      showToast('6 haneli kodu yaz.');
      return;
    }
    if (entered != p.code) {
      p.attempts++;
      if (p.attempts >= 5) {
        _set(() => pendingFamily = null);
        showToast('Çok fazla hatalı deneme. Yeniden kod gönder.');
      } else {
        showToast('Kod yanlış. ${5 - p.attempts} deneme hakkın kaldı.');
      }
      familyCode.clear();
      return;
    }
    _set(() => familyBusy = true);
    final ok = await _write(() => HzFirebase.family(me).add({
          'name': p.name,
          'relation': 'Aile Üyesi',
          'blood': 'Bilinmiyor',
          'note': formatPhone(p.phone),
          'phone': p.phone,
          'address': p.address,
          'verified': true,
          'memberUid': p.otherUid,
          'createdAt': FieldValue.serverTimestamp(),
        }));
    _set(() {
      familyBusy = false;
      if (ok) pendingFamily = null;
    });
    if (ok) {
      newMemberName.clear();
      newMemberPhone.clear();
      newMemberAddress.clear();
      familyCode.clear();
      showToast('${p.name} doğrulandı ve ailene eklendi.');
    }
  }

  Future<void> resendFamilyCode() async {
    final p = pendingFamily;
    if (p == null || familyBusy) return;
    _set(() => familyBusy = true);
    final code = (100000 + Random.secure().nextInt(900000)).toString();
    final sent = await _sendInboxMessage(
      toUid: p.otherUid,
      toName: p.otherName,
      toPhone: p.phone,
      text: '$userName için yeni Akım doğrulama kodun: $code (önceki kod geçersiz).',
    );
    _set(() {
      familyBusy = false;
      if (sent) {
        pendingFamily = PendingFamily(
          name: p.name,
          phone: p.phone,
          address: p.address,
          otherUid: p.otherUid,
          otherName: p.otherName,
          code: code,
        );
      }
    });
    if (sent) showToast('Yeni kod gönderildi.');
  }

  void cancelFamilyVerification() {
    familyCode.clear();
    _set(() => pendingFamily = null);
  }

  /// Bir kişinin Akım mesaj kutusuna (birebir sohbet) mesaj bırakır.
  /// Görevlendirme bildirimleri ve doğrulama kodları bununla gider.
  Future<bool> _sendInboxMessage({
    required String toUid,
    required String toName,
    required String toPhone,
    required String text,
  }) async {
    final me = uid;
    if (me == null || toUid.isEmpty || toUid == me) return false;
    final id = HzFirebase.chatId(me, toUid);
    return _write(() async {
      // Önce sohbet belgesi (mesaj kuralı üyeliği bu belgeden okur).
      await HzFirebase.chats.doc(id).set({
        'members': [me, toUid]..sort(),
        'names': {me: userName, toUid: toName},
        'phones': {me: phone, toUid: toPhone},
      }, SetOptions(merge: true));
      final batch = HzFirebase.db.batch();
      batch.set(HzFirebase.chatMessages(id).doc(), {
        'uid': me,
        'text': text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.update(HzFirebase.chats.doc(id), {
        'lastText': text,
        'lastAt': FieldValue.serverTimestamp(),
        'lastSender': me,
        'unread.$toUid': FieldValue.increment(1),
      });
      await batch.commit();
    });
  }

  /// Görevlendirilen kişiye mesaj kutusundan da haber verir.
  Future<void> notifyAssignment({
    required String toUid,
    required String toName,
    required String toPhone,
    required String text,
  }) async {
    if (toUid.isEmpty) return;
    final ok = await _sendInboxMessage(
      toUid: toUid,
      toName: toName,
      toPhone: toPhone,
      text: 'GÖREV (Akım koordinasyon): $text',
    );
    if (!ok) debugPrint('Görev mesajı gönderilemedi: $toName');
  }

  Future<void> removeFamilyMember(FamilyMember m) async {
    final ok = await _write(() => HzFirebase.family(uid!).doc(m.id).delete());
    if (ok) showToast('${m.name} kayıttan çıkarıldı.');
  }

  Future<void> updateMedical({
    required String blood,
    required String allergy,
    required String meds,
    required String address,
  }) async {
    final ok = await _write(() => HzFirebase.userDoc(uid!).update({
          'bloodType': blood.trim(),
          'allergies': allergy.trim(),
          'medication': meds.trim(),
          'address': address.trim(),
        }));
    if (ok) showToast('Acil kimliğin ve adresin güncellendi.');
  }

  // ---------------------------------------------------------------- yetkili paneli

  int get openUrgentCount => reports.where((r) => r.urgent && r.status == 0).length;
  int get onTheWayCount => reports.where((r) => r.urgent && r.status == 1).length;
  int get safeCount => reports.where((r) => !r.urgent).length;
  int get pendingApplications => applications.where((a) => a.status == 0).length;
  int get openRequests => adminRequests.where((r) => r.statusIndex < requestStages.length - 1).length;
  int get newHazards =>
      map.allActiveIncidents.where((i) => i.status == 0 && !i.type.isOpenRoad && i.type.key != 'enkaz').length;

  /// Açık taleplerdeki toplam malzeme ihtiyacı (çoktan aza).
  List<MapEntry<String, int>> get supplyDemand {
    final totals = <String, int>{};
    for (final r in adminRequests) {
      if (r.statusIndex >= requestStages.length - 1) continue;
      r.counts.forEach((k, v) => totals[k] = (totals[k] ?? 0) + v);
    }
    return totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  Future<void> setReportStatus(EmergencyReport r, int status, String message) async {
    final ok = await _write(() => HzFirebase.reports.doc(r.id).update({'status': status}));
    if (ok) showToast(message);
  }

  /// Bildirime gönüllü (ya da AFAD ekibi) yönlendirir.
  Future<void> assignReport(EmergencyReport r, {VolunteerProfile? volunteer}) async {
    final name = volunteer?.name ?? 'AFAD ekibi';
    final ok = await _write(() => HzFirebase.reports.doc(r.id).update({
          'status': 1,
          'assignedName': name,
          'assignedPhone': volunteer?.phone ?? '',
          'assignedUid': volunteer?.uid ?? '',
          'assignedAt': FieldValue.serverTimestamp(),
        }));
    if (ok) {
      showToast('${r.person.isEmpty ? 'Bildirim' : r.person} için $name yönlendirildi.');
      if (volunteer != null) {
        await notifyAssignment(
          toUid: volunteer.uid,
          toName: volunteer.name,
          toPhone: volunteer.phone,
          text: '${r.title} • ${r.person}${r.phone.isEmpty ? '' : ' (${formatPhone(r.phone)})'}'
              '${r.location.isEmpty ? '' : ' • ${r.location}'}. Lütfen hemen bölgeye git ve kişiyle iletişime geç.',
        );
      }
    }
  }

  Future<void> setRequestStatus(SupplyRequest req, int index) async {
    final ok = await _write(() => HzFirebase.requests.doc(req.docId).update({'statusIndex': index}));
    if (ok) showToast('${req.id}: ${requestStages[index]}');
  }

  Future<void> setApplicationStatus(VolunteerApplication a, int status) async {
    final ok = await _write(() async {
      final batch = HzFirebase.db.batch();
      batch.update(HzFirebase.applications.doc(a.id), {'status': status});
      if (status == 1) {
        batch.set(HzFirebase.volunteers.doc(a.id), {
          'name': a.name,
          'role': a.role,
          'phone': a.phone,
          'skills': a.skills,
          'approvedAt': FieldValue.serverTimestamp(),
        });
      } else {
        batch.delete(HzFirebase.volunteers.doc(a.id));
      }
      await batch.commit();
    });
    if (ok) {
      showToast(status == 1
          ? '${a.name} gönüllü olarak onaylandı.'
          : (status == 2 ? '${a.name} başvurusu reddedildi.' : '${a.name} tekrar beklemeye alındı.'));
    }
  }

  /// Duyuru, vatandaşların "AFAD Bölge Bilgilendirme" kanalına düşer.
  Future<bool> sendAnnouncement(String text, {String level = 'Bilgi'}) async {
    final content = text.trim();
    if (content.isEmpty) {
      showToast('Duyuru metnini yaz.');
      return false;
    }
    final prefix = level == 'Acil' ? 'ACİL: ' : (level == 'Uyarı' ? 'UYARI: ' : '');
    final ok = await _write(() => HzFirebase.messages(HzFirebase.afadChannel).add({
          'uid': uid,
          'fromUser': false,
          'sender': 'AFAD',
          'level': level,
          'text': '$prefix$content',
          'createdAt': FieldValue.serverTimestamp(),
        }));
    if (ok) showToast('Duyuru Sakarya / Adapazarı kanalına gönderildi.');
    return ok;
  }

  Future<void> deleteAnnouncement(Announcement a) async {
    final ok = await _write(() => HzFirebase.messages(HzFirebase.afadChannel).doc(a.id).delete());
    if (ok) showToast('Duyuru kaldırıldı.');
  }

  @override
  void dispose() {
    Whistle.stop();
    _toastTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    _dmSub?.cancel();
    _familyStatusSub?.cancel();
    _helpSub?.cancel();
    firstAidQuery.dispose();
    map.dispose();
    mesh.dispose();
    responderNote.dispose();
    chatDraft.dispose();
    newMemberName.dispose();
    newMemberPhone.dispose();
    newMemberAddress.dispose();
    familyCode.dispose();
    super.dispose();
  }
}

class HzScope extends InheritedNotifier<HzState> {
  const HzScope({super.key, required HzState super.notifier, required super.child});

  static HzState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HzScope>()!.notifier!;
}

/// Kodu gönderilmiş, onay bekleyen aile üyesi.
class PendingFamily {
  PendingFamily({
    required this.name,
    required this.phone,
    required this.address,
    required this.otherUid,
    required this.otherName,
    required this.code,
  });

  final String name;
  final String phone;
  final String address;
  final String otherUid;
  final String otherName;
  final String code;
  int attempts = 0;
}
