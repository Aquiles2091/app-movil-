import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/usuario.dart';
import '../repositories/usuario_repository.dart';
import 'api_client.dart';

class AuthService extends ChangeNotifier {
  AuthService({UsuarioRepository? usuarioRepository})
      : _usuarioRepository = usuarioRepository ?? UsuarioRepository();

  static const _keyUsuarioJson = 'session_usuario_json';
  static const _keyToken = 'session_token';

  final UsuarioRepository _usuarioRepository;

  Usuario? _usuarioActual;
  bool _inicializado = false;

  Usuario? get usuarioActual => _usuarioActual;
  bool get isLoggedIn => _usuarioActual != null;
  bool get inicializado => _inicializado;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_keyUsuarioJson);
    ApiClient.token = prefs.getString(_keyToken);
    if (json != null) {
      _usuarioActual = Usuario.fromMap(
        Map<String, dynamic>.from(jsonDecode(json) as Map),
      );
    }
    _inicializado = true;
    notifyListeners();
  }

  Future<bool> login(String numeroMensajero, String password) async {
    final usuario = await _usuarioRepository.validarLogin(
      numeroMensajero,
      password,
    );
    if (usuario == null) return false;

    _usuarioActual = usuario;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyUsuarioJson,
      jsonEncode(usuario.toSessionMap()),
    );
    if (ApiClient.token != null) {
      await prefs.setString(_keyToken, ApiClient.token!);
    }
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    _usuarioActual = null;
    ApiClient.token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUsuarioJson);
    await prefs.remove(_keyToken);
    notifyListeners();
  }
}
