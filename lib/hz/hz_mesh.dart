import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:nearby_connections/nearby_connections.dart' as nb;
import 'package:permission_handler/permission_handler.dart';

// İnternetsiz mesajlaşma: Google Nearby Connections (Bluetooth + Wi-Fi Direct).
// Yakındaki Akım kullanıcıları birbirini bulur ve otomatik bağlanır. Her mesaj
// bağlı telefonlar üzerinden en fazla 3 kez aktarılır (zincirleme ulaşım).
// Yalnızca Android uygulamasında çalışır; tarayıcıda çalışmaz.

class MeshPeer {
  MeshPeer(this.id, this.name);

  final String id;
  String name;
  bool connected = false;
  bool connecting = false;
}

class MeshMessage {
  MeshMessage({
    required this.id,
    required this.from,
    required this.text,
    required this.at,
    required this.mine,
    this.hops = 0,
    this.point,
  });

  final String id;
  final String from;
  final String text;
  final DateTime at;
  final bool mine;

  /// Kaç telefon üzerinden aktarıldı.
  final int hops;
  final LatLng? point;

  Map<String, dynamic> toJson(int hop) => {
        'i': id,
        'f': from,
        't': text,
        'a': at.millisecondsSinceEpoch,
        'h': hop,
        if (point != null) 'la': point!.latitude,
        if (point != null) 'lo': point!.longitude,
      };

  static MeshMessage? fromBytes(Uint8List bytes) {
    try {
      final d = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final la = d['la'];
      final lo = d['lo'];
      return MeshMessage(
        id: '${d['i']}',
        from: '${d['f'] ?? 'Bilinmiyor'}',
        text: '${d['t'] ?? ''}',
        at: DateTime.fromMillisecondsSinceEpoch(((d['a'] as num?) ?? 0).toInt()),
        mine: false,
        hops: ((d['h'] as num?) ?? 0).toInt(),
        point: (la is num && lo is num) ? LatLng(la.toDouble(), lo.toDouble()) : null,
      );
    } catch (_) {
      return null;
    }
  }
}

class HzMesh extends ChangeNotifier {
  HzMesh({required this.nickName, required this.toast, required this.myPoint});

  /// Kullanıcının adı.
  final String Function() nickName;
  final void Function(String message) toast;
  final LatLng? Function() myPoint;

  static const String _service = 'com.hackatlon.afad.akim';
  static const int _maxHops = 3;

  final nb.Nearby _nearby = nb.Nearby();
  final String _sid = Random().nextInt(0xFFFF).toRadixString(16).padLeft(4, '0');
  final Map<String, MeshPeer> peers = {};
  final List<MeshMessage> messages = [];
  final Set<String> _seen = {};
  final TextEditingController draft = TextEditingController();

  bool active = false;
  bool starting = false;
  bool shareLocation = true;
  String? error;

  String get _nick => '${nickName().trim().isEmpty ? 'Akım kullanıcısı' : nickName().trim()}#$_sid';

  int get connectedCount => peers.values.where((p) => p.connected).length;

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static String _display(String nick) {
    final i = nick.lastIndexOf('#');
    return i > 0 ? nick.substring(0, i) : nick;
  }

  // ---------------------------------------------------------------- başlat / durdur

  Future<void> start() async {
    if (!supported) {
      error = 'Bluetooth mesajlaşma yalnızca Android uygulamasında çalışır (tarayıcıda çalışmaz).';
      notifyListeners();
      return;
    }
    if (active || starting) return;
    starting = true;
    error = null;
    notifyListeners();
    try {
      final result = await [
        Permission.location,
        Permission.bluetoothScan,
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
        Permission.nearbyWifiDevices,
      ].request();
      final required = [
        Permission.location,
        Permission.bluetoothScan,
        Permission.bluetoothAdvertise,
        Permission.bluetoothConnect,
      ];
      final denied = required.where((p) {
        final st = result[p];
        return st != null && !st.isGranted && !st.isLimited;
      }).toList();
      if (denied.isNotEmpty) {
        error = 'Bluetooth, yakındaki cihazlar ve konum izinleri gerekli. '
            'Ayarlar > Uygulamalar > Akım > İzinler bölümünden izin verip tekrar dene.';
        return;
      }
      if (!await Permission.location.serviceStatus.isEnabled) {
        error = 'Konum (GPS) kapalı. Yakındaki telefonları bulmak için konumu açıp tekrar dene.';
        return;
      }
      final adv = await _nearby.startAdvertising(
        _nick,
        nb.Strategy.P2P_CLUSTER,
        onConnectionInitiated: _onInitiated,
        onConnectionResult: _onResult,
        onDisconnected: _onDisconnected,
        serviceId: _service,
      );
      final disc = await _nearby.startDiscovery(
        _nick,
        nb.Strategy.P2P_CLUSTER,
        onEndpointFound: _onFound,
        onEndpointLost: _onLost,
        serviceId: _service,
      );
      active = adv || disc;
      if (!active) error = 'Bluetooth başlatılamadı. Bluetooth\'u açıp tekrar dene.';
    } on PlatformException catch (e) {
      error = 'Bluetooth başlatılamadı: ${e.message ?? e.code}. Bluetooth ve konumun açık olduğundan emin ol.';
      await _stopRadios();
    } catch (e) {
      error = 'Bluetooth başlatılamadı: $e';
      await _stopRadios();
    } finally {
      starting = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    await _stopRadios();
    active = false;
    peers.clear();
    notifyListeners();
  }

  Future<void> _stopRadios() async {
    if (!supported) return;
    try {
      await _nearby.stopAdvertising();
      await _nearby.stopDiscovery();
      await _nearby.stopAllEndpoints();
    } catch (_) {}
  }

  // ---------------------------------------------------------------- bağlantı

  void _onFound(String id, String name, String serviceId) {
    final peer = peers.putIfAbsent(id, () => MeshPeer(id, _display(name)));
    peer.name = _display(name);
    notifyListeners();
    // İki telefon aynı anda istek göndermesin: adı küçük olan başlatır.
    if (_nick.compareTo(name) < 0) connect(id);
  }

  void _onLost(String? id) {
    if (id == null) return;
    final p = peers[id];
    if (p != null && !p.connected) peers.remove(id);
    notifyListeners();
  }

  Future<void> connect(String id) async {
    final p = peers[id];
    if (p == null || p.connected || p.connecting) return;
    p.connecting = true;
    notifyListeners();
    try {
      await _nearby.requestConnection(
        _nick,
        id,
        onConnectionInitiated: _onInitiated,
        onConnectionResult: _onResult,
        onDisconnected: _onDisconnected,
      );
    } catch (e) {
      p.connecting = false;
      debugPrint('Bağlantı isteği başarısız: $e');
      notifyListeners();
    }
  }

  void _onInitiated(String id, nb.ConnectionInfo info) {
    final p = peers.putIfAbsent(id, () => MeshPeer(id, _display(info.endpointName)));
    p.connecting = true;
    notifyListeners();
    _nearby.acceptConnection(id, onPayLoadRecieved: _onPayload).catchError((Object e) {
      debugPrint('Bağlantı kabul edilemedi: $e');
      return false;
    });
  }

  void _onResult(String id, nb.Status status) {
    final p = peers[id];
    if (p == null) return;
    p.connecting = false;
    p.connected = status == nb.Status.CONNECTED;
    notifyListeners();
    if (p.connected) {
      toast('${p.name} ile Bluetooth bağlantısı kuruldu.');
      // Bağlantı yokken yazılan ve son 2 saatte alınan mesajları ilet.
      final since = DateTime.now().subtract(const Duration(hours: 2));
      for (final m in messages) {
        if (m.at.isAfter(since) && m.hops < _maxHops) _sendTo(id, m, m.mine ? 0 : m.hops + 1);
      }
    }
  }

  void _onDisconnected(String id) {
    final p = peers[id];
    if (p == null) return;
    p.connected = false;
    p.connecting = false;
    notifyListeners();
  }

  // ---------------------------------------------------------------- mesajlar

  void _onPayload(String fromId, nb.Payload payload) {
    final bytes = payload.bytes;
    if (payload.type != nb.PayloadType.BYTES || bytes == null) return;
    final m = MeshMessage.fromBytes(bytes);
    if (m == null || _seen.contains(m.id)) return;
    _seen.add(m.id);
    messages.add(m);
    notifyListeners();
    toast('Bluetooth mesajı • ${m.from}: ${m.text}');
    // Zincirleme aktarım: diğer bağlı telefonlara gönder.
    if (m.hops < _maxHops) {
      for (final p in peers.values) {
        if (p.connected && p.id != fromId) _sendTo(p.id, m, m.hops + 1);
      }
    }
  }

  Future<void> send([String? quick]) async {
    final text = (quick ?? draft.text).trim();
    if (text.isEmpty) return;
    if (!active) {
      toast('Önce "Bluetooth\'u başlat" düğmesine bas.');
      return;
    }
    final m = MeshMessage(
      id: '$_sid-${DateTime.now().microsecondsSinceEpoch}',
      from: nickName().trim().isEmpty ? 'Akım kullanıcısı' : nickName().trim(),
      text: text,
      at: DateTime.now(),
      mine: true,
      point: shareLocation ? myPoint() : null,
    );
    _seen.add(m.id);
    messages.add(m);
    if (quick == null) draft.clear();
    notifyListeners();
    final targets = peers.values.where((p) => p.connected).toList();
    if (targets.isEmpty) {
      toast('Şu an bağlı kimse yok. Mesajın, biri bağlandığında otomatik gönderilecek.');
      return;
    }
    for (final p in targets) {
      _sendTo(p.id, m, 0);
    }
  }

  void _sendTo(String id, MeshMessage m, int hop) {
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(m.toJson(hop))));
    _nearby.sendBytesPayload(id, bytes).catchError((Object e) {
      debugPrint('Bluetooth mesajı gönderilemedi: $e');
    });
  }

  void toggleShareLocation() {
    shareLocation = !shareLocation;
    notifyListeners();
  }

  @override
  void dispose() {
    _stopRadios();
    draft.dispose();
    super.dispose();
  }
}
