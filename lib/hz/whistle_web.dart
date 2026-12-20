import 'dart:js_interop';

@JS('AudioContext')
extension type _AudioContext._(JSObject _) implements JSObject {
  external factory _AudioContext();
  external _Oscillator createOscillator();
  external _Gain createGain();
  external JSObject get destination;
  external double get currentTime;
  external String get state;
  external JSPromise<JSAny?> resume();
}

extension type _Oscillator._(JSObject _) implements JSObject {
  external set type(String value);
  external _Param get frequency;
  external JSObject connect(JSObject destination);
  external void start();
  external void stop();
  external void disconnect();
}

extension type _Gain._(JSObject _) implements JSObject {
  external _Param get gain;
  external JSObject connect(JSObject destination);
}

extension type _Param._(JSObject _) implements JSObject {
  external void setValueAtTime(double value, double time);
}

/// Web Audio API ile yüksek frekanslı kurtarma düdüğü.
class Whistle {
  static _AudioContext? _ctx;
  static _Oscillator? _osc;

  static bool start() {
    try {
      final ctx = _ctx ??= _AudioContext();
      if (ctx.state == 'suspended') ctx.resume();
      final osc = ctx.createOscillator();
      final gain = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(2950, ctx.currentTime);
      gain.gain.setValueAtTime(0.18, ctx.currentTime);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start();
      _osc = osc;
      return true;
    } catch (_) {
      return false;
    }
  }

  static void stop() {
    final osc = _osc;
    _osc = null;
    if (osc == null) return;
    try {
      osc.stop();
      osc.disconnect();
    } catch (_) {}
  }
}
