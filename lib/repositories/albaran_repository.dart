import '../config/api_config.dart';
import '../models/albaran.dart';
import '../models/usuario.dart';
import '../services/api_client.dart';

/// Persistencia de albaranes en PostgreSQL vía API (Render).
class AlbaranRepository {
  AlbaranRepository({ApiClient? api}) : _api = api ?? ApiClient();

  final ApiClient _api;

  Future<String> previsualizarSiguienteNumeroAlbaran() async {
    final data = await _api.getJson('/albaranes/siguiente-numero');
    return data['numero'] as String;
  }

  Future<int> insertar(Albaran albaran) async {
    final body = albaran.toMap();
    body.remove('id');
    body.remove('numero_albaran');
    body['facturado'] = false;
    body['origen'] = albaran.origen ?? 'movil';

    final data = await _api.postJson('/albaranes', body);
    return data['id'] as int;
  }

  Future<List<Albaran>> listarTodos({int? limite}) async {
    final path = limite != null
        ? '/albaranes?limite=$limite'
        : '/albaranes';
    final list = await _api.getJsonList(path);
    return list
        .map((e) => Albaran.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Albaran> obtenerPorId(int id) async {
    final data = await _api.getJson('/albaranes/$id');
    return Albaran.fromMap(data);
  }

  Future<Albaran> buscarPorNumero(String numero) async {
    final limpio = Uri.encodeComponent(numero.trim());
    final data = await _api.getJson('/albaranes/numero/$limpio');
    return Albaran.fromMap(data);
  }

  Future<Albaran> registrarVisita({
    required int id,
    String? incidencia,
    String? estado,
  }) async {
    final data = await _api.postJson('/albaranes/$id/visita', {
      if (incidencia != null) 'incidencia': incidencia,
      if (estado != null) 'estado': estado,
    });
    return Albaran.fromMap(data);
  }

  Future<Albaran> actualizarSeguimiento({
    required int id,
    String? incidencia,
    int? numeroVisitas,
    String? estado,
    String? firmaDestinatario,
    String? fotoDocumento,
    String? nombreDestinatario,
    String? idDestinatario,
  }) async {
    final data = await _api.patchJson('/albaranes/$id', {
      if (incidencia != null) 'incidencia': incidencia,
      if (numeroVisitas != null) 'numero_visitas': numeroVisitas,
      if (estado != null) 'estado': estado,
      if (firmaDestinatario != null) 'firma_destinatario': firmaDestinatario,
      if (fotoDocumento != null) 'foto_documento': fotoDocumento,
      if (nombreDestinatario != null) 'nombre_destinatario': nombreDestinatario,
      if (idDestinatario != null) 'id_destinatario': idDestinatario,
    });
    return Albaran.fromMap(data);
  }

  Future<void> subirEvidencia({
    required int albaranId,
    required String tipo,
    required String imagenBase64,
    required Usuario usuario,
    String? nota,
  }) async {
    await _api.postJson('/albaranes/$albaranId/evidencias', {
      'tipo': tipo,
      'imagen': imagenBase64,
      'nota': nota,
      'usuario_id': usuario.id,
      'usuario_numero': usuario.numeroMensajero,
      'usuario_nombre': usuario.nombre,
    });
  }

  Future<List<Albaran>> listarPorCliente(String numeroCliente) async {
    final list = await _api.getJsonList(
      '/albaranes/cliente/${Uri.encodeComponent(numeroCliente)}',
    );
    return list
        .map((e) => Albaran.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<Albaran>> listarPendientesFacturacionPorCliente(
    String numeroCliente,
  ) async {
    final list = await _api.getJsonList(
      '/albaranes/pendientes/${Uri.encodeComponent(numeroCliente)}',
    );
    return list
        .map((e) => Albaran.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<int> marcarComoFacturado(List<int> ids) async {
    if (ids.isEmpty) return 0;
    final data = await _api.patchJson('/albaranes/facturar', {'ids': ids});
    return data['actualizados'] as int? ?? 0;
  }

  String get urlServidor => ApiConfig.baseUrl;
}
