import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';

// Firebase bağlantısı: giriş (telefon + şifre) ve Firestore yolları.
//
// Telefon numarası, Firebase'in e-posta/şifre girişinde kullanıcı adı olarak
// kullanılır: 0532 123 45 67 -> 905321234567@hazir-app.com. SMS gönderilmez.
//
// Firestore yapısı:
//   users/{uid}                      profil, isAdmin, çanta, simülasyon, güvende durumu
//   users/{uid}/family/{id}          aile üyeleri ve evcil hayvanlar
//   reports/{id}                     acil bildirimler ve "güvendeyim" bildirimleri
//   requests/{id}                    ihtiyaç talepleri
//   applications/{uid}               gönüllü başvurusu
//   hazards/{id}                     tehlike bildirimleri
//   channels/afad-sakarya/messages   AFAD duyuruları
//   phones/{telefon}                 telefon → kullanıcı (mesaj ve aile durumu için)
//   chats/{uid1_uid2}/messages       telefonla başlatılan birebir sohbetler
//   volunteers/{uid}                 yetkilinin onayladığı gönüllüler
//   places/{id}                      toplanma alanı, dağıtım noktası, depo
//   corridors/{id}                   erişilebilir ulaşım koridorları
//   vehicles/{id}                    gönüllülerin sağladığı lojistik araçları
//   transports/{id}                  tahliye / nakil talepleri
//   config/app                       afet başlangıcı, rota servisi anahtarı

class HzAuthException implements Exception {
  HzAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

class HzFirebase {
  static const _emailDomain = 'hazir-app.com';
  static const _kPhone = 'hz_last_phone';
  static const _kRemember = 'hz_remember';

  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseFirestore get db => FirebaseFirestore.instance;
  static User? get user => auth.currentUser;

  static const afadChannel = 'afad-sakarya';

  static DocumentReference<Map<String, dynamic>> userDoc(String uid) => db.collection('users').doc(uid);
  static CollectionReference<Map<String, dynamic>> family(String uid) => userDoc(uid).collection('family');
  static CollectionReference<Map<String, dynamic>> get reports => db.collection('reports');
  static CollectionReference<Map<String, dynamic>> get requests => db.collection('requests');
  static CollectionReference<Map<String, dynamic>> get applications => db.collection('applications');
  static CollectionReference<Map<String, dynamic>> get hazards => db.collection('hazards');
  static CollectionReference<Map<String, dynamic>> messages(String channel) =>
      db.collection('channels').doc(channel).collection('messages');
  static CollectionReference<Map<String, dynamic>> get phones => db.collection('phones');
  static CollectionReference<Map<String, dynamic>> get chats => db.collection('chats');
  static CollectionReference<Map<String, dynamic>> chatMessages(String chatId) =>
      chats.doc(chatId).collection('messages');
  static CollectionReference<Map<String, dynamic>> get volunteers => db.collection('volunteers');
  static CollectionReference<Map<String, dynamic>> get places => db.collection('places');
  static CollectionReference<Map<String, dynamic>> get corridors => db.collection('corridors');
  static CollectionReference<Map<String, dynamic>> get vehicles => db.collection('vehicles');
  static CollectionReference<Map<String, dynamic>> get transports => db.collection('transports');
  static DocumentReference<Map<String, dynamic>> get appConfig => db.collection('config').doc('app');

  /// İki kişinin sohbet kimliği (sıralı uid'ler).
  static String chatId(String a, String b) => (a.compareTo(b) < 0) ? '${a}_$b' : '${b}_$a';

  /// Uygulama açılırken bir kez çağrılır.
  static Future<void> init() async {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    // "Beni hatırla" kapalıysa telefonda önceki oturum kapatılır
    // (web'de bunu Firebase'in oturum kalıcılığı yapar).
    if (!kIsWeb && auth.currentUser != null && !await remember()) {
      await auth.signOut();
    }
  }

  // ---------------------------------------------------------------- telefon

  /// Türkiye numarasını her zaman 90 ile başlayan 12 haneye çevirir.
  /// 0532 123 45 67, 532 123 45 67, +90 532 123 45 67, 0090 532..., +90 0532...
  /// hepsi 905321234567 olur.
  static String normalizePhone(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('00')) d = d.substring(2);
    if (d.startsWith('90') && d.length > 12) d = '90${d.substring(2).replaceFirst(RegExp(r'^0+'), '')}';
    if (!(d.startsWith('90') && d.length == 12)) d = d.replaceFirst(RegExp(r'^0+'), '');
    if (d.length == 10) d = '90$d';
    return d;
  }

  /// Önceki sürümün biçimi (bu biçimle açılmış hesaplar için).
  static String _legacyPhone(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    if (d.startsWith('0')) d = '9$d';
    if (d.length == 10 && d.startsWith('5')) d = '90$d';
    return d;
  }

  /// Aranacak olası telefon kayıtları (yeni biçim önce).
  static List<String> phoneCandidates(String raw) =>
      {normalizePhone(raw), _legacyPhone(raw)}.where((p) => p.isNotEmpty).toList();

  static String _email(String phone) => '${normalizePhone(phone)}@$_emailDomain';

  static Future<String?> lastPhone() async => (await SharedPreferences.getInstance()).getString(_kPhone);

  static Future<bool> remember() async => (await SharedPreferences.getInstance()).getBool(_kRemember) ?? true;

  static Future<void> _saveLogin(String phone, bool remember) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPhone, phone);
    await p.setBool(_kRemember, remember);
  }

  // ---------------------------------------------------------------- giriş / kayıt

  static Future<void> _persistence(bool remember) async {
    if (kIsWeb) await auth.setPersistence(remember ? Persistence.LOCAL : Persistence.SESSION);
  }

  static Future<User> signIn({required String phone, required String password, required bool remember}) async {
    try {
      await _persistence(remember);
      UserCredential cred;
      try {
        cred = await auth.signInWithEmailAndPassword(email: _email(phone), password: password);
      } on FirebaseAuthException catch (e) {
        final legacy = '${_legacyPhone(phone)}@$_emailDomain';
        final retry = legacy != _email(phone) &&
            const ['invalid-credential', 'user-not-found', 'wrong-password', 'invalid-email'].contains(e.code);
        if (!retry) rethrow;
        cred = await auth.signInWithEmailAndPassword(email: legacy, password: password);
      }
      await _saveLogin(phone.trim(), remember);
      return cred.user!;
    } on FirebaseAuthException catch (e) {
      throw HzAuthException(_message(e));
    }
  }

  static Future<User> register({
    required String name,
    required String phone,
    required String password,
    required bool remember,
  }) async {
    try {
      await _persistence(remember);
      final cred = await auth.createUserWithEmailAndPassword(email: _email(phone), password: password);
      final user = cred.user!;
      await user.updateDisplayName(name);
      await _createProfile(user.uid, name, normalizePhone(phone));
      await _saveLogin(phone.trim(), remember);
      return user;
    } on FirebaseAuthException catch (e) {
      throw HzAuthException(_message(e));
    }
  }

  /// Yeni kullanıcının profili ve telefon kaydı.
  static Future<void> _createProfile(String uid, String name, String phone) async {
    final batch = db.batch();
    batch.set(userDoc(uid), {
      'name': name,
      'phone': phone,
      'city': 'Sakarya, Adapazarı',
      'bloodType': '',
      'allergies': '',
      'medication': '',
      'isAdmin': false,
      'bagChecked': <String>[],
      'simulationDone': false,
      'safe': {'reported': false, 'time': ''},
      'lastRead': <String, dynamic>{},
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(phones.doc(phone), {'uid': uid, 'name': name, 'safe': false, 'safeTime': ''});
    await batch.commit();
  }

  /// Profil yoksa (ör. Firebase konsolundan açılan hesap) oluşturur; isAdmin döner.
  static Future<bool> ensureProfile(User user) async {
    final snap = await userDoc(user.uid).get();
    final phone = (user.email ?? '').split('@').first;
    if (!snap.exists) {
      await _createProfile(user.uid, user.displayName ?? 'Kullanıcı', phone);
      return false;
    }
    // Eski hesaplarda telefon kaydı yoksa ekle (mesajlaşma için).
    final data = snap.data() ?? {};
    final p = (data['phone'] as String?) ?? phone;
    if (p.isNotEmpty) {
      final phoneDoc = await phones.doc(p).get();
      if (!phoneDoc.exists) {
        await phones.doc(p).set({'uid': user.uid, 'name': data['name'] ?? '', 'safe': false, 'safeTime': ''});
      }
    }
    return data['isAdmin'] == true;
  }

  static Future<void> signOut() => auth.signOut();

  static String _message(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-email':
        return 'Telefon numarası veya şifre hatalı.';
      case 'email-already-in-use':
        return 'Bu telefon numarasıyla zaten bir hesap var. Giriş yapmayı dene.';
      case 'weak-password':
        return 'Şifre en az 6 karakter olmalı.';
      case 'network-request-failed':
        return 'İnternet bağlantısı yok. Bağlantını kontrol edip tekrar dene.';
      case 'too-many-requests':
        return 'Çok fazla deneme yapıldı. Biraz bekleyip tekrar dene.';
      case 'operation-not-allowed':
        return 'Firebase\'de E-posta/Şifre girişi açık değil (Authentication > Sign-in method).';
      default:
        return e.message ?? 'Giriş yapılamadı (${e.code}).';
    }
  }
}

/// Firestore zaman damgasını ekranda gösterilecek metne çevirir:
/// bugünse "19:24", dünse "Dün", daha eskiyse "18.12".
String hzTime(Object? value) {
  final DateTime t = value is Timestamp ? value.toDate() : DateTime.now();
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  if (day == today) return '${two(t.hour)}:${two(t.minute)}';
  if (today.difference(day).inDays == 1) return 'Dün';
  return '${two(t.day)}.${two(t.month)}';
}

/// "şimdi", "5 dk önce", "2 sa önce", "3 gün önce".
String hzAgo(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'şimdi';
  if (d.inMinutes < 60) return '${d.inMinutes} dk önce';
  if (d.inHours < 24) return '${d.inHours} sa önce';
  return '${d.inDays} gün önce';
}
