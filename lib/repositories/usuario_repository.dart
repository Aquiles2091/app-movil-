import '../models/rol_usuario.dart';
import '../models/usuario.dart';
import '../services/api_client.dart';

class UsuarioRepository {
  UsuarioRepository({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  Future<Usuario?> validarLogin(String numeroMensajero, String password) async {
    try {
      final data = await _api.postJson('/auth/login', {
        'numero_mensajero': numeroMensajero.trim(),
        'password': password,
      });
      ApiClient.token = data['token'] as String?;
      return Usuario.fromMap(data);
    } on ApiException catch (e) {
      if (e.statusCode == 401) return null;
      rethrow;
    }
  }

  Future<int> crear({
    required String numeroMensajero,
    required String nombre,
    required String password,
    required RolUsuario rol,
  }) async {
    final data = await _api.postJson('/usuarios', {
      'numero_mensajero': numeroMensajero.trim(),
      'nombre': nombre.trim(),
      'password': password,
      'rol': rol.name,
    });
    return data['id'] as int;
  }

  Future<List<Usuario>> listarTodos() async {
    final list = await _api.getJsonList('/usuarios');
    return list
        .map((e) => Usuario.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
