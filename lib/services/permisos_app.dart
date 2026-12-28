import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class PermisosApp {
  static Future<void> pedirAlEntrar() async {
    if (kIsWeb) return;
    await [
      Permission.camera,
      Permission.microphone,
      Permission.contacts,
      Permission.phone,
      Permission.locationWhenInUse,
    ].request();
    final ubicacion = await Permission.locationWhenInUse.status;
    if (ubicacion.isGranted) {
      await Permission.locationAlways.request();
    }
  }

  static Future<bool> asegurarCamara() async {
    if (kIsWeb) return true;
    var estado = await Permission.camera.status;
    if (!estado.isGranted) {
      estado = await Permission.camera.request();
    }
    return estado.isGranted;
  }
}
