import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

// Acil durum düdüğü: uluslararası tehlike işareti olan 3 kısa ötüş, döngüde.
// Ses dosyası: assets/sounds/whistle.wav (yaklaşık 3,1 kHz, enkaz altından
// duyulabilmesi için yüksek frekans). Telefonda ve tarayıcıda çalar.
class Whistle {
  static AudioPlayer? _player;

  /// Sesi başlatır; başlatılamazsa false döner.
  static Future<bool> start() async {
    try {
      final player = _player ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.loop);
      await player.play(AssetSource('sounds/whistle.wav'), volume: 1.0);
      return true;
    } catch (e) {
      debugPrint('Düdük çalınamadı: $e');
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }
}
