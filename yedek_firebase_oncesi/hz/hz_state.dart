import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import 'hz_data.dart';
import 'hz_style.dart';
import 'whistle.dart';

/// Uygulamanın tüm durumu (Gemini Canvas'taki App bileşeninin karşılığı).
class HzState extends ChangeNotifier {
  // Gezinme
  String activeTab = 'once';
  String? subScreen;
  String disasterType = 'deprem';

  // Kullanıcı durumu
  final List<BagItem> bagItems = initialBagItems();
  bool simulationDone = false;
  bool familyProfileDone = true;
  bool isSafeReported = true;
  String safeTime = '19:23';

  // Alt ekran durumları
  FirstAidTopic? activeFirstAid;
  final TextEditingController firstAidQuery = TextEditingController();
  String selectedReason = 'r1';
  final TextEditingController responderNote = TextEditingController();
  Volunteer? responderDispatched;

  final List<String> volunteerSkills = ['İlk yardım', 'KPR'];
  bool volunteerDocUploaded = false;
  bool isVolunteerRegistered = false;

  final Map<String, int> supplyCart = {'s1': 1, 's3': 2};
  final List<SupplyRequest> submittedRequests = [
    SupplyRequest('REQ-408', 'Su (1), Battaniye (2)', 1, '19:35'),
  ];

  final List<Hazard> hazards = initialHazards();

  final List<Conversation> conversations = initialConversations();
  String? openChatId;
  final TextEditingController chatDraft = TextEditingController();

  final List<FamilyMember> familyMembers = initialFamily();
  final TextEditingController newMemberName = TextEditingController();

  // Acil araçlar
  bool sosOpen = false;
  EmergencyAction? triageModal;
  bool whistleActive = false;
  bool flashlightActive = false;
  String? toastMsg;
  Timer? _toastTimer;

  // Çanta, simülasyon ve yakınımdakiler filtreleri
  String bagFilter = 'Tümü';
  int simIndex = 0;
  String? simSelected;
  String nearbyCat = 'Tümü';

  // Yetkili paneli
  final List<EmergencyReport> reports = initialReports();
  final List<VolunteerApplication> applications = initialApplications();

  HzState() {
    firstAidQuery.addListener(notifyListeners);
    if (isSafeReported) reports.insert(0, _safeReport());
  }

  EmergencyReport _safeReport() => EmergencyReport(
        id: 'safe-omer',
        title: 'Binadan çıktım, güvendeyim',
        sub: 'Ailesine ve AFAD\'a iletildi',
        person: 'Ömer Gübrüzcan',
        detail: 'Kan grubu A Rh+',
        location: 'Adapazarı • Millet Bahçesi yönünde',
        time: safeTime,
        icon: Lu.checkCircle2,
        urgent: false,
      );

  // ---------------------------------------------------------------- türetilen

  int get bagCheckedCount => bagItems.where((i) => i.checked).length;
  bool get bagDone => bagCheckedCount >= 12;
  int get completedModules =>
      (familyProfileDone ? 1 : 0) + (simulationDone ? 1 : 0) + (bagDone ? 1 : 0);
  int get unreadTotal => conversations.fold(0, (sum, c) => sum + c.unread);
  DisasterContext get contextInfo => disasterContexts.firstWhere((d) => d.id == disasterType);

  /// Görünüm değişince kaydırma başa döner.
  String get viewKey => '$activeTab|$subScreen|$openChatId|${activeFirstAid?.id}';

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

  void handleToggleSafe() {
    if (isSafeReported) {
      _set(() {
        isSafeReported = false;
        reports.removeWhere((r) => r.id == 'safe-omer');
      });
      showToast('Güvende bildirimi geri alındı.');
    } else {
      _set(() {
        safeTime = nowClock();
        isSafeReported = true;
        reports.insert(0, _safeReport());
      });
      showToast('Güvende olduğun ailene ve AFAD ekiplerine iletildi.');
    }
  }

  // ---------------------------------------------------------------- çanta

  void toggleBagItem(String id) => _set(() {
        final item = bagItems.firstWhere((i) => i.id == id);
        item.checked = !item.checked;
      });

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

  void registerVolunteer() {
    _set(() {
      isVolunteerRegistered = true;
      subScreen = null;
      applications.removeWhere((a) => a.id == 'a-omer');
      applications.insert(
        0,
        VolunteerApplication('a-omer', 'Ömer Gübrüzcan', 'Hazır kullanıcısı • Adapazarı',
            List.of(volunteerSkills), volunteerDocUploaded ? 'İlk_Yardim_Sertifikasi.pdf' : null, nowClock()),
      );
    });
    showToast('Gönüllü müdahaleci başvurun onaylandı! Teşekkürler Ömer.');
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

  void submitNeeds() {
    if (supplyTotal == 0) return;
    final summary = supplyCart.entries
        .where((e) => e.value > 0)
        .map((e) => '${supplyItems.firstWhere((s) => s.id == e.key).name} (${e.value})')
        .join(', ');
    _set(() {
      submittedRequests.insert(
        0,
        SupplyRequest('REQ-${410 + Random().nextInt(500)}', summary, 0, nowClock()),
      );
      supplyCart.clear();
    });
    showToast('İhtiyaç talebin AFAD lojistik ekibine iletildi.');
  }

  void advanceRequest(SupplyRequest req) =>
      _set(() => req.statusIndex = min(3, req.statusIndex + 1));

  // ---------------------------------------------------------------- yakınımdakiler / tehlike

  void setNearbyCat(String c) => _set(() => nearbyCat = c);

  void quickHazard(String label) {
    _set(() => hazards.insert(
          0,
          Hazard('h-${DateTime.now().millisecondsSinceEpoch}', label, 'Mevcut konumun yakınında', '30 m',
              'Şimdi', true),
        ));
    showToast('"$label" çevrendeki kullanıcılara ve AFAD\'a bildirildi.');
  }

  // ---------------------------------------------------------------- mesajlar

  void openChat(String chatId) => _set(() {
        openChatId = chatId;
        for (final c in conversations) {
          if (c.id == chatId) c.unread = 0;
        }
      });

  void closeChat() => _set(() => openChatId = null);

  void sendMessage([String? quickText]) {
    final content = (quickText ?? chatDraft.text).trim();
    if (content.isEmpty || openChatId == null) return;
    final time = nowClock();
    _set(() {
      final c = conversations.firstWhere((c) => c.id == openChatId);
      c.time = time;
      c.messages.add(ChatMessage('msg-${DateTime.now().millisecondsSinceEpoch}', 'Sen', content, time, true));
      chatDraft.clear();
    });
  }

  // ---------------------------------------------------------------- profil

  void addFamilyMember() {
    final name = newMemberName.text.trim();
    if (name.isEmpty) return;
    _set(() {
      familyMembers.add(FamilyMember(
          'f-${DateTime.now().millisecondsSinceEpoch}', name, 'Aile Üyesi', 'Bilinmiyor', 'Yeni eklendi'));
      newMemberName.clear();
      familyProfileDone = true;
    });
    showToast('Hane kaydına yeni kişi eklendi.');
  }

  // ---------------------------------------------------------------- acil bildirim (vatandaş)

  /// Sıkıştım / Bina yıkıldı / Yaralıyım / Biri enkaz altında: "Hemen Gönder".
  void sendTriage() {
    final t = triageModal;
    if (t == null) return;
    _set(() {
      triageModal = null;
      reports.insert(
        0,
        EmergencyReport(
          id: 'r-${DateTime.now().millisecondsSinceEpoch}',
          title: t.title,
          sub: t.sub,
          person: 'Ömer Gübrüzcan',
          detail: 'Kan grubu A Rh+',
          location: 'Adapazarı • GPS konumu paylaşıldı',
          time: nowClock(),
          icon: t.icon,
          urgent: true,
        ),
      );
    });
    showToast('"${t.title}" acil bildirimi GPS konumunla AFAD\'a iletildi.');
  }

  // ---------------------------------------------------------------- yetkili paneli
  // Not: Yetki kontrolü Firebase'e geçince (isAdmin) eklenecek.

  int get newUrgentCount => reports.where((r) => r.urgent && r.status == 0).length;
  int get pendingApplications => applications.where((a) => a.status == 0).length;
  int get openRequests => submittedRequests.where((r) => r.statusIndex < requestStages.length - 1).length;
  int get newHazards => hazards.where((h) => h.status == 0).length;

  void setReportStatus(EmergencyReport r, int status, String message) {
    _set(() => r.status = status);
    showToast(message);
  }

  void setApplicationStatus(VolunteerApplication a, int status) {
    _set(() {
      a.status = status;
      if (a.id == 'a-omer' && status == 2) isVolunteerRegistered = false;
    });
    showToast(status == 1 ? '${a.name} gönüllü olarak onaylandı.' : '${a.name} başvurusu reddedildi.');
  }

  void setHazardStatus(Hazard h, int status) {
    _set(() => h.status = status);
    showToast(status == 1 ? '"${h.title}" doğrulandı.' : '"${h.title}" kapatıldı.');
  }

  /// Duyuru, vatandaşların "AFAD Bölge Bilgilendirme" kanalına düşer.
  bool sendAnnouncement(String text) {
    final content = text.trim();
    if (content.isEmpty) return false;
    final time = nowClock();
    _set(() {
      final c = conversations.firstWhere((c) => c.id == 'c2');
      c.messages.add(ChatMessage('a-${DateTime.now().millisecondsSinceEpoch}', 'AFAD', content, time, false));
      c.time = time;
      c.unread += 1;
    });
    showToast('Duyuru Sakarya / Adapazarı kanalına gönderildi.');
    return true;
  }

  @override
  void dispose() {
    Whistle.stop();
    _toastTimer?.cancel();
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
