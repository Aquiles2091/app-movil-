import '../models/albaran.dart';
import '../repositories/albaran_repository.dart';

/// Resumen por cliente para la futura app de facturación e impresión de cobro.
class ResumenClienteFacturacion {
  const ResumenClienteFacturacion({
    required this.numeroCliente,
    required this.totalAlbaranes,
    required this.totalBultos,
    required this.albaranes,
  });

  final String numeroCliente;
  final int totalAlbaranes;
  final int totalBultos;
  final List<Albaran> albaranes;
}

class ReporteFacturacionService {
  ReporteFacturacionService({AlbaranRepository? repository})
      : _repository = repository ?? AlbaranRepository();

  final AlbaranRepository _repository;

  Future<ResumenClienteFacturacion?> resumenPendientePorCliente(
    String numeroCliente,
  ) async {
    final albaranes =
        await _repository.listarPendientesFacturacionPorCliente(numeroCliente);
    if (albaranes.isEmpty) return null;

    final totalBultos =
        albaranes.fold<int>(0, (sum, a) => sum + a.numeroBultos);

    return ResumenClienteFacturacion(
      numeroCliente: numeroCliente,
      totalAlbaranes: albaranes.length,
      totalBultos: totalBultos,
      albaranes: albaranes,
    );
  }

  Future<void> marcarFacturados(List<int> ids) =>
      _repository.marcarComoFacturado(ids);
}
