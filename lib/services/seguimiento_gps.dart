import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'api_client.dart';

class SeguimientoGps extends ChangeNotifier {
  SeguimientoGps._();

  static final SeguimientoGps instancia = SeguimientoGps._();

  Timer? _comprobacion;
  StreamSubscription<Position>? _posiciones;
  DateTime? _ultimoEnvio;
  bool _arrancado = false;
  bool activo = false;
  String mensaje = 'El seguimiento se activa con servicios en reparto.';

  Future<void> iniciar() async {
    if (_arrancado) return;
    _arrancado = true;
    await _comprobar();
    _comprobacion ??= Timer.periodic(const Duration(seconds: 15), (_) {
      _comprobar();
    });
  }

  Future<void> detener() async {
    _arrancado = false;
    _comprobacion?.cancel();
    _comprobacion = null;
    await _pararFlujo();
    activo = false;
    mensaje = 'Seguimiento GPS detenido.';
    notifyListeners();
  }

  Future<void> _comprobar() async {
    if (!_arrancado) return;
    try {
      final estado = await ApiClient().getJson('/seguimiento/estado');
      final debeSeguir = estado['activo'] == true;
      if (!debeSeguir) {
        await _pararFlujo();
        activo = false;
        mensaje = 'Sin servicios en reparto. El GPS está en pausa.';
        notifyListeners();
        return;
      }
      final permiso = await _asegurarPermiso();
      if (!permiso) return;
      if (_posiciones == null) await _abrirFlujo();
    } catch (_) {
      mensaje = 'No se pudo consultar el estado del seguimiento.';
      notifyListeners();
    }
  }

  Future<bool> _asegurarPermiso() async {
    final servicio = await Geolocator.isLocationServiceEnabled();
    if (!servicio) {
      activo = false;
      mensaje = 'Activa la ubicación del teléfono para el seguimiento.';
      notifyListeners();
      return false;
    }
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied ||
        permiso == LocationPermission.deniedForever) {
      activo = false;
      mensaje = 'Concede el permiso de ubicación para seguir el reparto.';
      notifyListeners();
      return false;
    }
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS) &&
        permiso == LocationPermission.whileInUse) {
      await Geolocator.requestPermission();
    }
    return true;
  }

  Future<void> _abrirFlujo() async {
    final ajustes = _ajustes();
    _posiciones = Geolocator.getPositionStream(locationSettings: ajustes).listen(
      _enviar,
      onError: (_) {
        mensaje = 'No se pudo leer la ubicación del teléfono.';
        notifyListeners();
      },
    );
    final actual = await Geolocator.getCurrentPosition(
      locationSettings: ajustes,
    );
    await _enviar(actual);
  }

  LocationSettings _ajustes() {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 50,
        intervalDuration: const Duration(seconds: 15),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'Pulido Express',
          notificationText: 'Seguimiento de reparto activo',
          notificationChannelName: 'Seguimiento GPS',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 50,
    );
  }

  Future<void> _enviar(Position posicion) async {
    final ahora = DateTime.now();
    if (_ultimoEnvio != null &&
        ahora.difference(_ultimoEnvio!) < const Duration(seconds: 12)) {
      return;
    }
    _ultimoEnvio = ahora;
    try {
      await ApiClient().postJson('/seguimiento/posicion', {
        'latitud': posicion.latitude,
        'longitud': posicion.longitude,
        'precision_metros': posicion.accuracy,
      });
      activo = true;
      mensaje = 'Seguimiento GPS activo.';
      notifyListeners();
    } on ApiException catch (error) {
      if (error.statusCode == 409) {
        await _pararFlujo();
        activo = false;
        mensaje = 'Sin servicios en reparto. El GPS está en pausa.';
      } else {
        mensaje = 'No se pudo enviar la ubicación.';
      }
      notifyListeners();
    } catch (_) {
      mensaje = 'No se pudo enviar la ubicación.';
      notifyListeners();
    }
  }

  Future<void> _pararFlujo() async {
    await _posiciones?.cancel();
    _posiciones = null;
    _ultimoEnvio = null;
  }
}
