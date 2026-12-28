import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/albaran.dart';
import '../repositories/albaran_repository.dart';
import '../widgets/vista_firma.dart';

class ResumenEntregaScreen extends StatefulWidget {
  const ResumenEntregaScreen({
    super.key,
    required this.albaran,
    required this.repository,
  });

  final Albaran albaran;
  final AlbaranRepository repository;

  @override
  State<ResumenEntregaScreen> createState() => _ResumenEntregaScreenState();
}

class _ResumenEntregaScreenState extends State<ResumenEntregaScreen> {
  late Albaran _albaran;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _albaran = widget.albaran;
    _cargar();
  }

  Future<void> _cargar() async {
    if (_albaran.id == null) {
      setState(() => _cargando = false);
      return;
    }
    try {
      final fresco = await widget.repository.obtenerPorId(_albaran.id!);
      if (!mounted) return;
      setState(() {
        _albaran = fresco;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final formato = DateFormat('dd/MM/yyyy HH:mm');
    String fechaHora(DateTime? fecha) =>
        fecha == null ? '—' : formato.format(fecha);
    final firma = VistaFirma.decodificar(_albaran.firmaDestinatario);

    return Scaffold(
      appBar: AppBar(
        title: Text(_albaran.numeroAlbaran),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      color: Colors.green.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle,
                              color: Colors.green.shade700,
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Entregado',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  Text('Asignación: ${fechaHora(_albaran.fechaAsignacion)}'),
                                  if (_albaran.fechaIncidencia != null)
                                    Text('Incidencia: ${fechaHora(_albaran.fechaIncidencia)}'),
                                  Text('Entrega: ${fechaHora(_albaran.fechaEntrega)}'),
                                  Text('Visitas: ${_albaran.numeroVisitas}'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _BloqueResumen(
                      titulo: 'Servicio',
                      filas: [
                        _FilaResumen('Albarán', _albaran.numeroAlbaran),
                        _FilaResumen('Destinatario', _albaran.nombreDestinoVisible),
                        _FilaResumen('Dirección', _albaran.destinatarioDireccion),
                        _FilaResumen('C.P.', _albaran.destinatarioCodigoPostal),
                        _FilaResumen('Teléfono', _albaran.destinatarioTelefono),
                        _FilaResumen('Referencia', _albaran.numeroReferencia),
                        _FilaResumen('Bultos', '${_albaran.numeroBultos}'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _BloqueResumen(
                      titulo: 'Persona que recibe',
                      filas: [
                        _FilaResumen('Nombre', _albaran.nombreQuienRecibe),
                        _FilaResumen('Documento', _albaran.idDestinatario),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Firma',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    if (firma == null)
                      const Text('No hay firma registrada.')
                    else
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(firma, fit: BoxFit.contain),
                      ),
                  ],
                ),
    );
  }
}

class _BloqueResumen extends StatelessWidget {
  const _BloqueResumen({required this.titulo, required this.filas});

  final String titulo;
  final List<_FilaResumen> filas;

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

class _FilaResumen extends StatelessWidget {
  const _FilaResumen(this.etiqueta, this.valor);

  final String etiqueta;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade700,
                ),
          ),
          Text(
            (valor == null || valor!.isEmpty) ? '—' : valor!,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}
