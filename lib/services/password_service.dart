import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Hash de contraseñas para almacenamiento local en SQLite.
class PasswordService {
  static String hash(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  static bool verificar(String password, String hashGuardado) {
    return hash(password) == hashGuardado;
  }
}
