import 'enums.dart';

/// Datos extraídos de un código QR o de barras del paquete.
class DatosPaqueteEscaneado {
  const DatosPaqueteEscaneado({
    this.codigoRaw,
    this.numeroCliente,
    this.numeroReferencia,
    this.numeroBultos,
    this.tipoOperacion,
    this.tipoServicio,
    this.tipoPaquete,
    this.nombreDestinatario,
    this.idDestinatario,
  });

  final String? codigoRaw;
  final String? numeroCliente;
  final String? numeroReferencia;
  final int? numeroBultos;
  final TipoOperacion? tipoOperacion;
  final TipoServicio? tipoServicio;
  final TipoPaquete? tipoPaquete;
  final String? nombreDestinatario;
  final String? idDestinatario;

  bool get tieneDatosCompletos =>
      numeroCliente != null &&
      numeroReferencia != null &&
      numeroBultos != null;
}
