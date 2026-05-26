import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:signature/signature.dart';

import '../models/albaran.dart';
import '../models/datos_paquete_escaneado.dart';
import '../models/enums.dart';
import '../models/usuario.dart';
import '../repositories/albaran_repository.dart';
import '../services/parser_codigo_paquete.dart';
import '../widgets/pad_firma.dart';
import 'escaner_codigo_screen.dart';

class NuevoAlbaranScreen extends StatefulWidget {
  const NuevoAlbaranScreen({
    super.key,
    required this.repository,
    required this.usuario,
  });

  final AlbaranRepository repository;
  final Usuario usuario;

  @override
  State<NuevoAlbaranScreen> createState() => _NuevoAlbaranScreenState();
}

class _NuevoAlbaranScreenState extends State<NuevoAlbaranScreen> {
  final _formKey = GlobalKey<FormState>();
  final _clienteController = TextEditingController();
  final _referenciaController = TextEditingController();
  final _bultosController = TextEditingController(text: '1');
  final _codigoEscaneadoController = TextEditingController();
  final _nombreDestinatarioController = TextEditingController();
  final _idDestinatarioController = TextEditingController();
  final _firmaController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );

  String? _numeroAlbaran;
  TipoOperacion _tipoOperacion = TipoOperacion.recepcion;
  TipoServicio _tipoServicio = TipoServicio.normal24;
  TipoPaquete _tipoPaquete = TipoPaquete.local;
  bool _cargandoNumero = true;
  bool _guardando = false;

  bool get _esEntrega => _tipoOperacion == TipoOperacion.entrega;

  @override
  void initState() {
    super.initState();
    _cargarNumeroAlbaran();
  }

  Future<void> _cargarNumeroAlbaran() async {
    try {
      final numero =
          await widget.repository.previsualizarSiguienteNumeroAlbaran();
      if (mounted) {
        setState(() {
          _numeroAlbaran = numero;
          _cargandoNumero = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargandoNumero = false);
        _mostrarError('No se pudo generar el número de albarán: $e');
      }
    }
  }

  Future<void> _escanearPaquete() async {
    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const EscanerCodigoScreen(
          titulo: 'Escanear código del paquete',
        ),
      ),
    );
    if (codigo != null && mounted) {
      _aplicarDatosEscaneados(ParserCodigoPaquete.parsear(codigo));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Datos del paquete cargados desde el código'),
        ),
      );
    }
  }

  void _aplicarDatosEscaneados(DatosPaqueteEscaneado datos) {
    if (datos.numeroCliente != null) {
      _clienteController.text = datos.numeroCliente!;
    }
    if (datos.numeroReferencia != null) {
      _referenciaController.text = datos.numeroReferencia!;
    }
    if (datos.numeroBultos != null && datos.numeroBultos! > 0) {
      _bultosController.text = datos.numeroBultos.toString();
    }
    final codigo = datos.codigoRaw ?? datos.numeroReferencia;
    if (codigo != null) {
      _codigoEscaneadoController.text = codigo;
    }
    if (datos.tipoOperacion != null) {
      _tipoOperacion = datos.tipoOperacion!;
    }
    if (datos.tipoServicio != null) {
      _tipoServicio = datos.tipoServicio!;
    }
    if (datos.tipoPaquete != null) {
      _tipoPaquete = datos.tipoPaquete!;
    }
    if (datos.nombreDestinatario != null) {
      _nombreDestinatarioController.text = datos.nombreDestinatario!;
    }
    if (datos.idDestinatario != null) {
      _idDestinatarioController.text = datos.idDestinatario!;
    }
    setState(() {});
  }

  Future<String?> _obtenerFirmaBase64() async {
    if (_firmaController.isEmpty) return null;
    final bytes = await _firmaController.toPngBytes();
    if (bytes == null || bytes.isEmpty) return null;
    return base64Encode(bytes);
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate() || _numeroAlbaran == null) return;

    if (_esEntrega && _firmaController.isEmpty) {
      _mostrarError('El destinatario debe firmar en el recuadro');
      return;
    }

    setState(() => _guardando = true);

    try {
      final codigoEscaneado = _codigoEscaneadoController.text.trim();
      final firmaBase64 = _esEntrega ? await _obtenerFirmaBase64() : null;

      final albaran = Albaran(
        numeroAlbaran: _numeroAlbaran!,
        numeroCliente: _clienteController.text.trim(),
        numeroReferencia: _referenciaController.text.trim(),
        numeroBultos: int.parse(_bultosController.text.trim()),
        tipoOperacion: _tipoOperacion,
        tipoServicio: _tipoServicio,
        tipoPaquete: _tipoPaquete,
        fechaCreacion: DateTime.now(),
        codigoEscaneado:
            codigoEscaneado.isEmpty ? null : codigoEscaneado,
        nombreDestinatario: _esEntrega
            ? _nombreDestinatarioController.text.trim()
            : null,
        idDestinatario:
            _esEntrega ? _idDestinatarioController.text.trim() : null,
        firmaDestinatario: firmaBase64,
        usuarioId: widget.usuario.id,
        usuarioNumero: widget.usuario.numeroMensajero,
        usuarioNombre: widget.usuario.nombre,
        usuarioRol: widget.usuario.rol,
      );

      await widget.repository.insertar(albaran);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Albarán guardado correctamente'),
          backgroundColor: Colors.green.shade700,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _mostrarError('Error al guardar: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red.shade700),
    );
  }

  @override
  void dispose() {
    _clienteController.dispose();
    _referenciaController.dispose();
    _bultosController.dispose();
    _codigoEscaneadoController.dispose();
    _nombreDestinatarioController.dispose();
    _idDestinatarioController.dispose();
    _firmaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuevo albarán'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: _cargandoNumero
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _TarjetaNumeroAlbaran(numero: _numeroAlbaran!),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _escanearPaquete,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Escanear código del paquete'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _clienteController,
                    decoration: const InputDecoration(
                      labelText: 'Número de cliente',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _referenciaController,
                    decoration: const InputDecoration(
                      labelText: 'Número de referencia',
                      prefixIcon: Icon(Icons.tag_outlined),
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _codigoEscaneadoController,
                    decoration: const InputDecoration(
                      labelText: 'Código escaneado (opcional)',
                      hintText: 'Se rellena al escanear el paquete',
                      prefixIcon: Icon(Icons.qr_code_2),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _bultosController,
                    decoration: const InputDecoration(
                      labelText: 'Número de bultos',
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Requerido';
                      final n = int.tryParse(v);
                      if (n == null || n < 1) return 'Mínimo 1 bulto';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Tipo de operación',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<TipoOperacion>(
                    segments: TipoOperacion.values
                        .map(
                          (t) => ButtonSegment(
                            value: t,
                            label: Text(
                              t.etiqueta,
                              style: const TextStyle(fontSize: 12),
                            ),
                            icon: Icon(
                              t == TipoOperacion.recepcion
                                  ? Icons.download
                                  : Icons.upload,
                            ),
                          ),
                        )
                        .toList(),
                    selected: {_tipoOperacion},
                    onSelectionChanged: (s) =>
                        setState(() => _tipoOperacion = s.first),
                  ),
                  if (_esEntrega) ...[
                    const SizedBox(height: 24),
                    _SeccionDestinatarioSpen(
                      nombreController: _nombreDestinatarioController,
                      idController: _idDestinatarioController,
                      firmaController: _firmaController,
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Tipo de servicio',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<TipoServicio>(
                    initialValue: _tipoServicio,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                    ),
                    items: TipoServicio.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.etiqueta),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _tipoServicio = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tipo de paquete',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: TipoPaquete.values.map((t) {
                      final seleccionado = _tipoPaquete == t;
                      return FilterChip(
                        label: Text(t.etiqueta),
                        selected: seleccionado,
                        onSelected: (_) => setState(() => _tipoPaquete = t),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    onPressed: _guardando ? null : _guardar,
                    icon: _guardando
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save),
                    label: Text(
                      _guardando ? 'Guardando...' : 'Guardar albarán',
                    ),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SeccionDestinatarioSpen extends StatelessWidget {
  const _SeccionDestinatarioSpen({
    required this.nombreController,
    required this.idController,
    required this.firmaController,
  });

  final TextEditingController nombreController;
  final TextEditingController idController;
  final SignatureController firmaController;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.secondaryContainer.withValues(alpha: 0.5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_shipping_outlined,
                  color: colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Destinatario en entrega',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Identificación del receptor (estilo SPEN)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: nombreController,
              decoration: const InputDecoration(
                labelText: 'Nombre del destinatario',
                hintText: 'Nombre y apellidos',
                prefixIcon: Icon(Icons.badge_outlined),
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Obligatorio en entregas';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: idController,
              decoration: const InputDecoration(
                labelText: 'ID destinatario (SPEN)',
                hintText: 'Ej. SPEN-12345678',
                prefixIcon: Icon(Icons.fingerprint),
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Obligatorio en entregas';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            PadFirma(
              controller: firmaController,
              altura: 200,
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaNumeroAlbaran extends StatelessWidget {
  const _TarjetaNumeroAlbaran({required this.numero});

  final String numero;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.receipt_long,
              size: 40,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Número de albarán',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  Text(
                    numero,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    'Asignado automáticamente',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
