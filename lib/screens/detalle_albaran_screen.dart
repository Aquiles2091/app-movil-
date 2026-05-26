import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/albaran.dart';
import '../widgets/vista_firma.dart';

class DetalleAlbaranScreen extends StatelessWidget {
  const DetalleAlbaranScreen({super.key, required this.albaran});

  final Albaran albaran;

  @override
  Widget build(BuildContext context) {
    final fecha = DateFormat('dd/MM/yyyy HH:mm').format(albaran.fechaCreacion);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(albaran.numeroAlbaran),
        backgroundColor: colorScheme.primaryContainer,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    albaran.esEntrega ? Icons.upload : Icons.download,
                    size: 40,
                    color: colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          albaran.tipoOperacion.etiqueta,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(fecha),
                        const SizedBox(height: 4),
                        if (albaran.registradoPorEtiqueta != null)
                          Text(
                            albaran.registradoPorEtiqueta!,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        const SizedBox(height: 4),
                        _EstadoFacturacion(facturado: albaran.facturado),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _SeccionDetalle(
            titulo: 'Datos del envío',
            filas: [
              _FilaDetalle('Cliente', albaran.numeroCliente),
              _FilaDetalle('Referencia', albaran.numeroReferencia),
              _FilaDetalle('Bultos', albaran.numeroBultos.toString()),
              if (albaran.codigoEscaneado != null &&
                  albaran.codigoEscaneado!.isNotEmpty)
                _FilaDetalle('Código escaneado', albaran.codigoEscaneado!),
              _FilaDetalle('Servicio', albaran.tipoServicio.etiqueta),
              _FilaDetalle('Paquete', albaran.tipoPaquete.etiqueta),
            ],
          ),
          if (albaran.esEntrega) ...[
            const SizedBox(height: 16),
            Card(
              elevation: 0,
              color: colorScheme.secondaryContainer.withValues(alpha: 0.5),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Destinatario',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 12),
                    if (albaran.nombreDestinatario != null &&
                        albaran.nombreDestinatario!.isNotEmpty)
                      _FilaDetalle(
                        'Nombre',
                        albaran.nombreDestinatario!,
                      ),
                    if (albaran.idDestinatario != null &&
                        albaran.idDestinatario!.isNotEmpty)
                      _FilaDetalle('ID SPEN', albaran.idDestinatario!),
                    const SizedBox(height: 16),
                    VistaFirma(firmaBase64: albaran.firmaDestinatario),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EstadoFacturacion extends StatelessWidget {
  const _EstadoFacturacion({required this.facturado});

  final bool facturado;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          facturado ? Icons.check_circle : Icons.pending,
          size: 18,
          color: facturado ? Colors.green.shade700 : Colors.orange.shade800,
        ),
        const SizedBox(width: 6),
        Text(
          facturado ? 'Facturado' : 'Pendiente de facturar',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _SeccionDetalle extends StatelessWidget {
  const _SeccionDetalle({required this.titulo, required this.filas});

  final String titulo;
  final List<_FilaDetalle> filas;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Divider(height: 24),
            ...filas,
          ],
        ),
      ),
    );
  }
}

class _FilaDetalle extends StatelessWidget {
  const _FilaDetalle(this.etiqueta, this.valor);

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              etiqueta,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.grey.shade700,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
