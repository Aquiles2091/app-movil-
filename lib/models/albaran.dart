import 'enums.dart';
import 'rol_usuario.dart';

class Albaran {
  const Albaran({
    this.id,
    required this.numeroAlbaran,
    required this.numeroCliente,
    required this.numeroReferencia,
    required this.numeroBultos,
    required this.tipoOperacion,
    required this.tipoServicio,
    required this.tipoPaquete,
    required this.fechaCreacion,
    this.facturado = false,
    this.codigoEscaneado,
    this.nombreDestinatario,
    this.idDestinatario,
    this.firmaDestinatario,
    this.usuarioId,
    this.usuarioNumero,
    this.usuarioNombre,
    this.usuarioRol,
  });

  final int? id;
  final String numeroAlbaran;
  final String numeroCliente;
  final String numeroReferencia;
  final int numeroBultos;
  final TipoOperacion tipoOperacion;
  final TipoServicio tipoServicio;
  final TipoPaquete tipoPaquete;
  final DateTime fechaCreacion;
  final bool facturado;
  final String? codigoEscaneado;
  final String? nombreDestinatario;
  final String? idDestinatario;
  final String? firmaDestinatario;
  final int? usuarioId;
  final String? usuarioNumero;
  final String? usuarioNombre;
  final RolUsuario? usuarioRol;

  bool get esEntrega => tipoOperacion == TipoOperacion.entrega;

  bool get tieneFirma =>
      firmaDestinatario != null && firmaDestinatario!.isNotEmpty;

  /// Ej: "Mensajero #MSG001 · Juan Mensajero"
  String? get registradoPorEtiqueta {
    if (usuarioNumero == null || usuarioNombre == null || usuarioRol == null) {
      return null;
    }
    return '${usuarioRol!.prefijoDetalle}$usuarioNumero · $usuarioNombre';
  }

  Albaran copyWith({
    int? id,
    String? numeroAlbaran,
    String? numeroCliente,
    String? numeroReferencia,
    int? numeroBultos,
    TipoOperacion? tipoOperacion,
    TipoServicio? tipoServicio,
    TipoPaquete? tipoPaquete,
    DateTime? fechaCreacion,
    bool? facturado,
    String? codigoEscaneado,
    String? nombreDestinatario,
    String? idDestinatario,
    String? firmaDestinatario,
    int? usuarioId,
    String? usuarioNumero,
    String? usuarioNombre,
    RolUsuario? usuarioRol,
  }) {
    return Albaran(
      id: id ?? this.id,
      numeroAlbaran: numeroAlbaran ?? this.numeroAlbaran,
      numeroCliente: numeroCliente ?? this.numeroCliente,
      numeroReferencia: numeroReferencia ?? this.numeroReferencia,
      numeroBultos: numeroBultos ?? this.numeroBultos,
      tipoOperacion: tipoOperacion ?? this.tipoOperacion,
      tipoServicio: tipoServicio ?? this.tipoServicio,
      tipoPaquete: tipoPaquete ?? this.tipoPaquete,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
      facturado: facturado ?? this.facturado,
      codigoEscaneado: codigoEscaneado ?? this.codigoEscaneado,
      nombreDestinatario: nombreDestinatario ?? this.nombreDestinatario,
      idDestinatario: idDestinatario ?? this.idDestinatario,
      firmaDestinatario: firmaDestinatario ?? this.firmaDestinatario,
      usuarioId: usuarioId ?? this.usuarioId,
      usuarioNumero: usuarioNumero ?? this.usuarioNumero,
      usuarioNombre: usuarioNombre ?? this.usuarioNombre,
      usuarioRol: usuarioRol ?? this.usuarioRol,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'numero_albaran': numeroAlbaran,
      'numero_cliente': numeroCliente,
      'numero_referencia': numeroReferencia,
      'numero_bultos': numeroBultos,
      'tipo_operacion': tipoOperacion.name,
      'tipo_servicio': tipoServicio.name,
      'tipo_paquete': tipoPaquete.name,
      'fecha_creacion': fechaCreacion.toIso8601String(),
      'facturado': facturado ? 1 : 0,
      'codigo_escaneado': codigoEscaneado,
      'nombre_destinatario': nombreDestinatario,
      'id_destinatario': idDestinatario,
      'firma_destinatario': firmaDestinatario,
      'usuario_id': usuarioId,
      'usuario_numero': usuarioNumero,
      'usuario_nombre': usuarioNombre,
      'usuario_rol': usuarioRol?.name,
    };
  }

  static bool _leerFacturado(dynamic value) {
    if (value is bool) return value;
    if (value is int) return value == 1;
    return false;
  }

  factory Albaran.fromMap(Map<String, dynamic> map) {
    final rolStr = map['usuario_rol'] as String?;
    return Albaran(
      id: map['id'] == null ? null : (map['id'] as num).toInt(),
      numeroAlbaran: map['numero_albaran'] as String,
      numeroCliente: map['numero_cliente'] as String,
      numeroReferencia: map['numero_referencia'] as String,
      numeroBultos: (map['numero_bultos'] as num).toInt(),
      tipoOperacion:
          TipoOperacion.values.byName(map['tipo_operacion'] as String),
      tipoServicio:
          TipoServicio.values.byName(map['tipo_servicio'] as String),
      tipoPaquete: TipoPaquete.values.byName(map['tipo_paquete'] as String),
      fechaCreacion: DateTime.parse(map['fecha_creacion'].toString()),
      facturado: _leerFacturado(map['facturado']),
      codigoEscaneado: map['codigo_escaneado'] as String?,
      nombreDestinatario: map['nombre_destinatario'] as String?,
      idDestinatario: map['id_destinatario'] as String?,
      firmaDestinatario: map['firma_destinatario'] as String?,
      usuarioId: map['usuario_id'] as int?,
      usuarioNumero: map['usuario_numero'] as String?,
      usuarioNombre: map['usuario_nombre'] as String?,
      usuarioRol:
          rolStr != null ? RolUsuario.values.byName(rolStr) : null,
    );
  }
}
