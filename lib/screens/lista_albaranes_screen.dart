import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/albaran.dart';
import '../repositories/albaran_repository.dart';
import 'detalle_albaran_screen.dart';

class ListaAlbaranesScreen extends StatefulWidget {
  const ListaAlbaranesScreen({super.key, required this.repository});

  final AlbaranRepository repository;

  @override
  State<ListaAlbaranesScreen> createState() => _ListaAlbaranesScreenState();
}

class _ListaAlbaranesScreenState extends State<ListaAlbaranesScreen> {
  List<Albaran> _albaranes = [];
  bool _cargando = true;
  final _formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final lista = await widget.repository.listarTodos(limite: 200);
      if (mounted) setState(() => _albaranes = lista);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Albaranes registrados'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargar,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _albaranes.isEmpty
              ? const Center(
                  child: Text('No hay albaranes registrados'),
                )
              : RefreshIndicator(
                  onRefresh: _cargar,
                  child: ListView.builder(
                    itemCount: _albaranes.length,
                    itemBuilder: (context, index) {
                      final a = _albaranes[index];
                      return _AlbaranTile(
                        albaran: a,
                        fecha: _formatoFecha.format(a.fechaCreacion),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  DetalleAlbaranScreen(albaran: a),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
    );
  }
}

class _AlbaranTile extends StatelessWidget {
  const _AlbaranTile({
    required this.albaran,
    required this.fecha,
    required this.onTap,
  });

  final Albaran albaran;
  final String fecha;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: onTap,
        isThreeLine: true,
        leading: CircleAvatar(
          child: Text(
            albaran.numeroBultos.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          albaran.numeroAlbaran,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cliente: ${albaran.numeroCliente} · Ref: ${albaran.numeroReferencia}',
            ),
            if (albaran.codigoEscaneado != null &&
                albaran.codigoEscaneado!.isNotEmpty)
              Text('Código: ${albaran.codigoEscaneado}'),
            if (albaran.esEntrega &&
                (albaran.nombreDestinatario?.isNotEmpty ?? false))
              Text(
                'Destinatario: ${albaran.nombreDestinatario}'
                '${albaran.idDestinatario != null ? ' · ID ${albaran.idDestinatario}' : ''}'
                '${albaran.tieneFirma ? ' · Firmado' : ''}',
              ),
            Text(
              '${albaran.tipoOperacion.etiqueta} · '
              '${albaran.tipoServicio.etiqueta} · '
              '${albaran.tipoPaquete.etiqueta}',
            ),
            if (albaran.registradoPorEtiqueta != null)
              Text(albaran.registradoPorEtiqueta!),
            Text(fecha),
          ],
        ),
        trailing: albaran.facturado
            ? Icon(Icons.check_circle, color: Colors.green.shade600)
            : Icon(Icons.pending, color: Colors.orange.shade700),
      ),
    );
  }
}
