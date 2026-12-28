import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class PermisosApp {
  static Future<void> _cola = Future.value();

  static Future<T> _enOrden<T>(Future<T> Function() accion) {
    final resultado = _cola.then((_) => accion());
    _cola = resultado.then((_) {}, onError: (_) {});
    return resultado;
  }

  static Future<void> pedirAlEntrar() {
    return _enOrden(() async {
      if (kIsWeb) return;
      await [
        Permission.microphone,
        Permission.contacts,
        Permission.phone,
        Permission.locationWhenInUse,
      ].request();
      final ubicacion = await Permission.locationWhenInUse.status;
      if (ubicacion.isGranted) {
        await Permission.locationAlways.request();
      }
    });
  }

  static Future<bool> asegurarCamara() {
    return _enOrden(() async {
      if (kIsWeb) return true;
      var estado = await Permission.camera.status;
      if (!estado.isGranted) {
        estado = await Permission.camera.request();
      }
      return estado.isGranted;
    });
  }
}
