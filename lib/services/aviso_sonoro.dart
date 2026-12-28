import 'package:audioplayers/audioplayers.dart';

class AvisoSonoro {
  AvisoSonoro._();

  static final AudioPlayer _player = AudioPlayer();

  static Future<void> beep() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/beep.wav'));
    } catch (_) {
      // El escaneo debe continuar aunque el dispositivo no reproduzca audio.
    }
  }
}
