import 'enums.dart';
import 'rol_usuario.dart';

class EvidenciaAlbaran {
  const EvidenciaAlbaran({
    required this.id,
    required this.tipo,
    this.imagen,
    this.nota,
    this.usuarioNombre,
    this.creadoEn,
  });

  final int id;
  final String tipo;
  final String? imagen;
  final String? nota;
  final String? usuarioNombre;
  final DateTime? creadoEn;

  String get etiqueta {
    switch (tipo) {
      case 'portal':
        return 'Portal';
      case 'direccion':
        return 'Dirección';
      case 'firma':
        return 'Firma';
      case 'documento':
        return 'Documento de identidad';
      default:
        return 'Otra evidencia';
    }
  }

  factory EvidenciaAlbaran.fromMap(Map<String, dynamic> map) {
    return EvidenciaAlbaran(
      id: (map['id'] as num).toInt(),
      tipo: map['tipo'] as String,
      imagen: map['imagen'] as String?,
      nota: map['nota'] as String?,
      usuarioNombre: map['usuario_nombre'] as String?,
      creadoEn: map['creado_en'] != null
          ? DateTime.tryParse(map['creado_en'].toString())
          : null,
    );
  }
}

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
    this.remitenteNombre,
    this.remitenteDireccion,
    this.remitenteCodigoPostal,
    this.remitenteTelefono,
    this.remitenteCorreo,
    this.destinatarioNombre,
    this.destinatarioDireccion,
    this.destinatarioCodigoPostal,
    this.destinatarioTelefono,
    this.destinatarioCorreo,
    this.incidencia,
    this.numeroVisitas = 0,
    this.estado = 'pendiente',
    this.fotoDocumento,
    this.origen,
    this.repartidorId,
    this.repartidorNumero,
    this.repartidorNombre,
    this.fechaAsignacion,
    this.fechaIncidencia,
    this.fechaEntrega,
    this.evidencias = const [],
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
  final String? remitenteNombre;
  final String? remitenteDireccion;
  final String? remitenteCodigoPostal;
  final String? remitenteTelefono;
  final String? remitenteCorreo;
  final String? destinatarioNombre;
  final String? destinatarioDireccion;
  final String? destinatarioCodigoPostal;
  final String? destinatarioTelefono;
  final String? destinatarioCorreo;
  final String? incidencia;
  final int numeroVisitas;
  final String estado;
  final String? fotoDocumento;
  final String? origen;
  final int? repartidorId;
  final String? repartidorNumero;
  final String? repartidorNombre;
  final DateTime? fechaAsignacion;
  final DateTime? fechaIncidencia;
  final DateTime? fechaEntrega;
  final List<EvidenciaAlbaran> evidencias;

  bool get esEntrega => tipoOperacion == TipoOperacion.entrega;

  bool get tieneFirma =>
      firmaDestinatario != null && firmaDestinatario!.isNotEmpty;

  String get nombreDestinoVisible =>
      (destinatarioNombre?.isNotEmpty ?? false)
          ? destinatarioNombre!
          : (nombreDestinatario ?? '');

  String get nombreQuienRecibe => nombreDestinatario ?? '';

  bool get tieneFotoRegistro => evidencias.any(
        (evidencia) =>
            evidencia.nota == 'Foto de registro' ||
            evidencia.tipo == 'portal' ||
            evidencia.tipo == 'direccion',
      );

  String get estadoEtiqueta {
    switch (estado) {
      case 'en_reparto':
        return 'En reparto';
      case 'entregado':
        return 'Entregado';
      case 'incidencia':
        return 'Incidencia';
      default:
        return 'Pendiente';
    }
  }

  /// Ej: "Mensajero #MSG001 · Juan Mensajero"
  String? get registradoPorEtiqueta {
    if (usuarioNumero == null || usuarioNombre == null || usuarioRol == null) {
      return null;
    }
    return '${usuarioRol!.prefijoDetalle}$usuarioNumero · $usuarioNombre';
  }

  String? get mensajeroAsignadoEtiqueta {
    if ((repartidorNumero == null || repartidorNumero!.isEmpty) &&
        (repartidorNombre == null || repartidorNombre!.isEmpty)) {
      return null;
    }
    if (repartidorNumero != null &&
        repartidorNumero!.isNotEmpty &&
        repartidorNombre != null &&
        repartidorNombre!.isNotEmpty) {
      return '$repartidorNumero · $repartidorNombre';
    }
    return repartidorNombre ?? repartidorNumero;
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
    String? remitenteNombre,
    String? remitenteDireccion,
    String? remitenteCodigoPostal,
    String? remitenteTelefono,
    String? remitenteCorreo,
    String? destinatarioNombre,
    String? destinatarioDireccion,
    String? destinatarioCodigoPostal,
    String? destinatarioTelefono,
    String? destinatarioCorreo,
    String? incidencia,
    int? numeroVisitas,
    String? estado,
    String? fotoDocumento,
    String? origen,
    int? repartidorId,
    String? repartidorNumero,
    String? repartidorNombre,
    DateTime? fechaAsignacion,
    DateTime? fechaIncidencia,
    DateTime? fechaEntrega,
    List<EvidenciaAlbaran>? evidencias,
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
      remitenteNombre: remitenteNombre ?? this.remitenteNombre,
      remitenteDireccion: remitenteDireccion ?? this.remitenteDireccion,
      remitenteCodigoPostal:
          remitenteCodigoPostal ?? this.remitenteCodigoPostal,
      remitenteTelefono: remitenteTelefono ?? this.remitenteTelefono,
      remitenteCorreo: remitenteCorreo ?? this.remitenteCorreo,
      destinatarioNombre: destinatarioNombre ?? this.destinatarioNombre,
      destinatarioDireccion:
          destinatarioDireccion ?? this.destinatarioDireccion,
      destinatarioCodigoPostal:
          destinatarioCodigoPostal ?? this.destinatarioCodigoPostal,
      destinatarioTelefono: destinatarioTelefono ?? this.destinatarioTelefono,
      destinatarioCorreo: destinatarioCorreo ?? this.destinatarioCorreo,
      incidencia: incidencia ?? this.incidencia,
      numeroVisitas: numeroVisitas ?? this.numeroVisitas,
      estado: estado ?? this.estado,
      fotoDocumento: fotoDocumento ?? this.fotoDocumento,
      origen: origen ?? this.origen,
      repartidorId: repartidorId ?? this.repartidorId,
      repartidorNumero: repartidorNumero ?? this.repartidorNumero,
      repartidorNombre: repartidorNombre ?? this.repartidorNombre,
      fechaAsignacion: fechaAsignacion ?? this.fechaAsignacion,
      fechaIncidencia: fechaIncidencia ?? this.fechaIncidencia,
      fechaEntrega: fechaEntrega ?? this.fechaEntrega,
      evidencias: evidencias ?? this.evidencias,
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
      'remitente_nombre': remitenteNombre,
      'remitente_direccion': remitenteDireccion,
      'remitente_codigo_postal': remitenteCodigoPostal,
      'remitente_telefono': remitenteTelefono,
      'remitente_correo': remitenteCorreo,
      'destinatario_nombre': destinatarioNombre,
      'destinatario_direccion': destinatarioDireccion,
      'destinatario_codigo_postal': destinatarioCodigoPostal,
      'destinatario_telefono': destinatarioTelefono,
      'destinatario_correo': destinatarioCorreo,
      'incidencia': incidencia,
      'numero_visitas': numeroVisitas,
      'estado': estado,
      'foto_documento': fotoDocumento,
      'origen': origen ?? 'movil',
    };
  }

  static bool _leerFacturado(dynamic value) {
    if (value is bool) return value;
    if (value is int) return value == 1;
    return false;
  }

  static String? _texto(dynamic value) {
    if (value == null) return null;
    final texto = value.toString();
    return texto.isEmpty ? null : texto;
  }

  static DateTime? _fecha(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  factory Albaran.fromMap(Map<String, dynamic> map) {
    final rolStr = map['usuario_rol'] as String?;
    final evidenciasRaw = map['evidencias'];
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
      codigoEscaneado: _texto(map['codigo_escaneado']),
      nombreDestinatario: _texto(map['nombre_destinatario']),
      idDestinatario: _texto(map['id_destinatario']),
      firmaDestinatario: _texto(map['firma_destinatario']),
      usuarioId: map['usuario_id'] == null
          ? null
          : (map['usuario_id'] as num).toInt(),
      usuarioNumero: _texto(map['usuario_numero']),
      usuarioNombre: _texto(map['usuario_nombre']),
      usuarioRol:
          rolStr != null ? RolUsuario.values.byName(rolStr) : null,
      remitenteNombre: _texto(map['remitente_nombre']),
      remitenteDireccion: _texto(map['remitente_direccion']),
      remitenteCodigoPostal: _texto(map['remitente_codigo_postal']),
      remitenteTelefono: _texto(map['remitente_telefono']),
      remitenteCorreo: _texto(map['remitente_correo']),
      destinatarioNombre: _texto(map['destinatario_nombre']),
      destinatarioDireccion: _texto(map['destinatario_direccion']),
      destinatarioCodigoPostal: _texto(map['destinatario_codigo_postal']),
      destinatarioTelefono: _texto(map['destinatario_telefono']),
      destinatarioCorreo: _texto(map['destinatario_correo']),
      incidencia: _texto(map['incidencia']),
      numeroVisitas: map['numero_visitas'] == null
          ? 0
          : (map['numero_visitas'] as num).toInt(),
      estado: _texto(map['estado']) ?? 'pendiente',
      fotoDocumento: _texto(map['foto_documento']),
      origen: _texto(map['origen']),
      repartidorId: map['repartidor_id'] == null
          ? null
          : (map['repartidor_id'] as num).toInt(),
      repartidorNumero: _texto(map['repartidor_numero']),
      repartidorNombre: _texto(map['repartidor_nombre']),
      fechaAsignacion: _fecha(map['fecha_asignacion']),
      fechaIncidencia: _fecha(map['fecha_incidencia']),
      fechaEntrega: _fecha(map['fecha_entrega']),
      evidencias: evidenciasRaw is List
          ? evidenciasRaw
              .map((e) => EvidenciaAlbaran.fromMap(
                    Map<String, dynamic>.from(e as Map),
                  ))
              .toList()
          : const [],
    );
  }
}
