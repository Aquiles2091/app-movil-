import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/albaran.dart';
import '../models/usuario.dart';
import '../repositories/albaran_repository.dart';
import 'detalle_albaran_screen.dart';
import 'resumen_entrega_screen.dart';

class ListaAlbaranesScreen extends StatefulWidget {
  const ListaAlbaranesScreen({
    super.key,
    required this.repository,
    required this.usuario,
  });

  final AlbaranRepository repository;
  final Usuario usuario;

  @override
  State<ListaAlbaranesScreen> createState() => _ListaAlbaranesScreenState();
}

class _ListaAlbaranesScreenState extends State<ListaAlbaranesScreen> {
  List<Albaran> _albaranes = [];
  bool _cargando = true;
  String? _error;
  final _formatoFecha = DateFormat('dd/MM/yyyy HH:mm');

  bool get _esMensajero => !widget.usuario.esAdministrador;

  int _compararServicios(Albaran a, Albaran b) {
    final orden = _ordenEstado(a.estado).compareTo(_ordenEstado(b.estado));
    if (orden != 0) return orden;
    return b.fechaCreacion.compareTo(a.fechaCreacion);
  }

  int _ordenEstado(String estado) {
    switch (estado) {
      case 'entregado':
        return 2;
      case 'incidencia':
        return 1;
      default:
        return 0;
    }
  }

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await widget.repository.listarTodos(limite: 200);
      lista.sort(_compararServicios);
      if (mounted) setState(() => _albaranes = lista);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_esMensajero ? 'Mis servicios' : 'Albaranes registrados'),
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
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _cargar,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : _albaranes.isEmpty
              ? Center(
                  child: Text(
                    _esMensajero
                        ? 'No tienes servicios asignados'
                        : 'No hay albaranes registrados',
                  ),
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
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => a.estado == 'entregado'
                                  ? ResumenEntregaScreen(
                                      albaran: a,
                                      repository: widget.repository,
                                    )
                                  : DetalleAlbaranScreen(
                                      albaran: a,
                                      repository: widget.repository,
                                      usuario: widget.usuario,
                                    ),
                            ),
                          );
                          _cargar();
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
    final detalleDestino = albaran.nombreDestinoVisible.isNotEmpty
        ? 'Destinatario: ${albaran.nombreDestinoVisible}'
        : 'Cliente: ${albaran.numeroCliente} · Ref: ${albaran.numeroReferencia}';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                child: Text(
                  albaran.numeroBultos.toString(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      albaran.numeroAlbaran,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(detalleDestino),
                    Text(
                      '${albaran.estadoEtiqueta} · ${albaran.numeroVisitas} visita(s)',
                    ),
                    if (albaran.codigoEscaneado != null &&
                        albaran.codigoEscaneado!.isNotEmpty)
                      Text('Código: ${albaran.codigoEscaneado}'),
                    Text(
                      '${albaran.tipoOperacion.etiqueta} · '
                      '${albaran.tipoServicio.etiqueta} · '
                      '${albaran.tipoPaquete.etiqueta}',
                    ),
                    if (albaran.mensajeroAsignadoEtiqueta != null)
                      Text('Asignado a: ${albaran.mensajeroAsignadoEtiqueta}'),
                    Text(
                      fecha,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _IconoEstado(estado: albaran.estado),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconoEstado extends StatelessWidget {
  const _IconoEstado({required this.estado});

  final String estado;

  @override
  Widget build(BuildContext context) {
    switch (estado) {
      case 'entregado':
        return Icon(Icons.check_circle, color: Colors.green.shade600, size: 28);
      case 'incidencia':
        return Icon(Icons.error, color: Colors.red.shade700, size: 28);
      case 'en_reparto':
        return Icon(Icons.circle, color: Colors.orange.shade700, size: 22);
      default:
        return Icon(Icons.circle_outlined, color: Colors.grey.shade600, size: 22);
    }
  }
}
