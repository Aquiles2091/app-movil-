import 'dart:convert';

import '../models/datos_paquete_escaneado.dart';
import '../models/enums.dart';

/// Interpreta códigos QR/barras con datos del paquete.
///
/// Formatos admitidos:
/// 1. JSON: `{"cliente":"...","referencia":"...","bultos":1,...}`
/// 2. Pipe: `cliente|referencia|bultos|operacion|servicio|paquete|codigo|nombre|id`
/// 3. Texto simple: se usa solo como referencia y código escaneado.
class ParserCodigoPaquete {
  static DatosPaqueteEscaneado parsear(String raw) {
    final texto = raw.trim();
    if (texto.isEmpty) {
      return const DatosPaqueteEscaneado();
    }

    if (texto.startsWith('{')) {
      final json = _parsearJson(texto);
      if (json != null) return json;
    }

    if (texto.contains('|')) {
      return _parsearPipe(texto);
    }

    return DatosPaqueteEscaneado(
      codigoRaw: texto,
      numeroReferencia: texto,
    );
  }

  static DatosPaqueteEscaneado? _parsearJson(String texto) {
    try {
      final dynamic decoded = jsonDecode(texto);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(
        decoded.map((k, v) => MapEntry(k.toString().toLowerCase(), v)),
      );

      return DatosPaqueteEscaneado(
        codigoRaw: _str(map, ['codigo', 'codigo_escaneado', 'code']),
        numeroCliente: _str(map, [
          'cliente',
          'numero_cliente',
          'numerocliente',
          'num_cliente',
        ]),
        numeroReferencia: _str(map, [
          'referencia',
          'numero_referencia',
          'numeroreferencia',
          'ref',
        ]),
        numeroBultos: _int(map, ['bultos', 'numero_bultos', 'numerobultos']),
        tipoOperacion: _enumOperacion(
          _str(map, ['operacion', 'tipo_operacion', 'tipooperacion']),
        ),
        tipoServicio: _enumServicio(
          _str(map, ['servicio', 'tipo_servicio', 'tiposervicio']),
        ),
        tipoPaquete: _enumPaquete(
          _str(map, ['paquete', 'tipo_paquete', 'tipopaquete']),
        ),
        nombreDestinatario: _str(map, [
          'nombre_destinatario',
          'destinatario',
          'nombre',
          'receptor',
        ]),
        idDestinatario: _str(map, [
          'id_destinatario',
          'id_spen',
          'spen',
          'iddestinatario',
        ]),
      );
    } catch (_) {
      return null;
    }
  }

  static DatosPaqueteEscaneado _parsearPipe(String texto) {
    final partes = texto.split('|').map((p) => p.trim()).toList();
    String? parte(int i) =>
        i < partes.length && partes[i].isNotEmpty ? partes[i] : null;

    return DatosPaqueteEscaneado(
      codigoRaw: parte(6) ?? parte(1),
      numeroCliente: parte(0),
      numeroReferencia: parte(1),
      numeroBultos: int.tryParse(parte(2) ?? ''),
      tipoOperacion: _enumOperacion(parte(3)),
      tipoServicio: _enumServicio(parte(4)),
      tipoPaquete: _enumPaquete(parte(5)),
      nombreDestinatario: parte(7),
      idDestinatario: parte(8),
    );
  }

  static String? _str(Map<String, dynamic> map, List<String> keys) {
    for (final k in keys) {
      final v = map[k];
      if (v != null && v.toString().trim().isNotEmpty) {
        return v.toString().trim();
      }
    }
    return null;
  }

  static int? _int(Map<String, dynamic> map, List<String> keys) {
    final s = _str(map, keys);
    return s != null ? int.tryParse(s) : null;
  }

  static TipoOperacion? _enumOperacion(String? valor) {
    if (valor == null) return null;
    final v = valor.toLowerCase().replaceAll(' ', '');
    for (final t in TipoOperacion.values) {
      if (t.name == v || t.etiqueta.toLowerCase().contains(v)) return t;
    }
    if (v.contains('entreg')) return TipoOperacion.entrega;
    if (v.contains('recep')) return TipoOperacion.recepcion;
    return null;
  }

  static TipoServicio? _enumServicio(String? valor) {
    if (valor == null) return null;
    final v = valor.toLowerCase().replaceAll(' ', '');
    for (final t in TipoServicio.values) {
      if (t.name == v) return t;
    }
    if (v.contains('express') || v.contains('12')) {
      return TipoServicio.express12;
    }
    if (v.contains('estandar') || v.contains('estándar')) {
      return TipoServicio.estandar;
    }
    if (v.contains('24') || v.contains('normal')) {
      return TipoServicio.normal24;
    }
    return null;
  }

  static TipoPaquete? _enumPaquete(String? valor) {
    if (valor == null) return null;
    final v = valor.toLowerCase();
    for (final t in TipoPaquete.values) {
      if (t.name == v || t.etiqueta.toLowerCase() == v) return t;
    }
    return null;
  }
}
