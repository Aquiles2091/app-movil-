import '../config/api_config.dart';
import '../models/albaran.dart';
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
