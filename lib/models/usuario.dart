import 'rol_usuario.dart';

class Usuario {
  const Usuario({
    this.id,
    required this.numeroMensajero,
    required this.nombre,
    this.passwordHash = '',
    required this.rol,
  });

  final int? id;
  final String numeroMensajero;
  final String nombre;
  final String passwordHash;
  final RolUsuario rol;

  bool get esAdministrador => rol == RolUsuario.administrador;

  String get etiquetaDetalle => '${rol.prefijoDetalle}$numeroMensajero · $nombre';

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'numero_mensajero': numeroMensajero,
      'nombre': nombre,
      'password_hash': passwordHash,
      'rol': rol.name,
    };
  }

  Map<String, dynamic> toSessionMap() {
    return {
      if (id != null) 'id': id,
      'numero_mensajero': numeroMensajero,
      'nombre': nombre,
      'rol': rol.name,
    };
  }

  factory Usuario.fromMap(Map<String, dynamic> map) {
    return Usuario(
      id: map['id'] == null ? null : (map['id'] as num).toInt(),
      numeroMensajero: map['numero_mensajero'] as String,
      nombre: map['nombre'] as String,
      passwordHash: map['password_hash'] as String? ?? '',
      rol: RolUsuario.values.byName(map['rol'] as String),
    );
  }
}
