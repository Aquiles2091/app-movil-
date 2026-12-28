import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:signature/signature.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/albaran.dart';
import '../models/usuario.dart';
import '../repositories/albaran_repository.dart';
import '../widgets/pad_firma.dart';
import '../widgets/vista_firma.dart';
import 'lista_albaranes_screen.dart';

class DetalleAlbaranScreen extends StatefulWidget {
  const DetalleAlbaranScreen({
    super.key,
    required this.albaran,
    required this.repository,
    required this.usuario,
  });

  final Albaran albaran;
  final AlbaranRepository repository;
  final Usuario usuario;

  @override
  State<DetalleAlbaranScreen> createState() => _DetalleAlbaranScreenState();
}

class _DetalleAlbaranScreenState extends State<DetalleAlbaranScreen> {
  late Albaran _albaran;
  late final TextEditingController _incidenciaController;
  late final TextEditingController _nombreController;
  late final TextEditingController _idController;
  final _firmaController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );
  final _picker = ImagePicker();
  bool _cargando = false;

  @override
  void initState() {
    super.initState();
    _albaran = widget.albaran;
    _incidenciaController = TextEditingController(text: _albaran.incidencia ?? '');
    _nombreController = TextEditingController(text: _nombreReceptorInicial(_albaran));
    _idController = TextEditingController(text: _documentoReceptorInicial(_albaran));
    _incidenciaController.addListener(() {
      if (mounted) setState(() {});
    });
    _recargar();
  }

  String _nombreReceptorInicial(Albaran albaran) {
    final receptor = albaran.nombreDestinatario ?? '';
    final destino = albaran.destinatarioNombre ?? '';
    if (receptor.isEmpty) return '';
    if (destino.isNotEmpty &&
        receptor == destino &&
        albaran.estado != 'entregado') {
      return '';
    }
    return receptor;
  }

  String _documentoReceptorInicial(Albaran albaran) {
    if (albaran.estado == 'entregado') return albaran.idDestinatario ?? '';
    return '';
  }

  @override
  void dispose() {
    _incidenciaController.dispose();
    _nombreController.dispose();
    _idController.dispose();
    _firmaController.dispose();
    super.dispose();
  }

  Future<void> _recargar() async {
    if (_albaran.id == null) return;
    try {
      final fresco = await widget.repository.obtenerPorId(_albaran.id!);
      if (!mounted) return;
      setState(() {
        _albaran = fresco;
        if (_nombreController.text.trim().isEmpty) {
          _nombreController.text = _nombreReceptorInicial(fresco);
        }
        if (_idController.text.trim().isEmpty) {
          _idController.text = _documentoReceptorInicial(fresco);
        }
      });
    } catch (_) {
      // El listado ya trajo un resumen; el detalle completo se reintenta luego.
    }
  }

  Future<void> _conCarga(Future<void> Function() accion) async {
    setState(() => _cargando = true);
    try {
      await accion();
      await _recargar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.red.shade700),
        );
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _registrarVisita({required bool entregado}) async {
    await _conCarga(() async {
      await widget.repository.registrarVisita(
        id: _albaran.id!,
        estado: entregado
            ? 'entregado'
            : (_albaran.estado == 'incidencia' ? 'incidencia' : 'en_reparto'),
      );
    });
  }

  Future<XFile?> _elegirImagen() async {
    try {
      return await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1600,
      );
    } catch (_) {
      return _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1600,
      );
    }
  }

  Future<void> _tomarFotoRegistro() async {
    final archivo = await _elegirImagen();
    if (archivo == null) return;
    final bytes = await archivo.readAsBytes();
    final incidenciaEscrita = _incidenciaController.text;
    await _conCarga(() async {
      await widget.repository.subirEvidencia(
        albaranId: _albaran.id!,
        tipo: 'otra',
        imagenBase64: base64Encode(bytes),
        usuario: widget.usuario,
        nota: 'Foto de registro',
      );
    });
    if (mounted && _incidenciaController.text != incidenciaEscrita) {
      _incidenciaController.text = incidenciaEscrita;
    }
  }

  bool get _hayIncidencia => _incidenciaController.text.trim().isNotEmpty;

  Future<bool> _confirmar(String mensaje) async {
    final aceptado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar'),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
    return aceptado == true;
  }

  Future<void> _volverAServicios() async {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => ListaAlbaranesScreen(
          repository: widget.repository,
          usuario: widget.usuario,
        ),
      ),
      (route) => route.isFirst,
    );
  }

  void _mostrarAviso(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red.shade700),
    );
  }

  Future<void> _guardarEntrega() async {
    final nombre = _nombreController.text.trim();
    final documento = _idController.text.trim();
    if (nombre.isEmpty || documento.isEmpty) {
      _mostrarAviso('Indica el nombre y el documento de quien recibe.');
      return;
    }
    if (_firmaController.isEmpty) {
      _mostrarAviso('La firma de quien recibe es obligatoria.');
      return;
    }
    final aceptado = await _confirmar(
      '¿Confirmas la entrega de este servicio?',
    );
    if (!aceptado) return;

    final bytes = await _firmaController.toPngBytes();
    if (bytes == null || bytes.isEmpty) {
      _mostrarAviso('No se pudo leer la firma.');
      return;
    }
    final firma = base64Encode(bytes);

    setState(() => _cargando = true);
    try {
      await widget.repository.subirEvidencia(
        albaranId: _albaran.id!,
        tipo: 'firma',
        imagenBase64: firma,
        usuario: widget.usuario,
      );
      await widget.repository.actualizarSeguimiento(
        id: _albaran.id!,
        nombreDestinatario: nombre,
        idDestinatario: documento,
        firmaDestinatario: firma,
        estado: 'entregado',
      );
      await _volverAServicios();
    } catch (e) {
      if (mounted) _mostrarAviso('$e');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _guardarIncidencia() async {
    if (!_albaran.tieneFotoRegistro) {
      _mostrarAviso('Para guardar la incidencia hace falta la foto de registro.');
      return;
    }
    final aceptado = await _confirmar(
      '¿Confirmas guardar la incidencia de este servicio?',
    );
    if (!aceptado) return;

    setState(() => _cargando = true);
    try {
      await widget.repository.registrarVisita(
        id: _albaran.id!,
        incidencia: _incidenciaController.text.trim(),
        estado: 'incidencia',
      );
      await _volverAServicios();
    } catch (e) {
      if (mounted) _mostrarAviso('$e');
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  String _fechaHora(DateTime? fecha) {
    if (fecha == null) return '—';
    return DateFormat('dd/MM/yyyy HH:mm').format(fecha);
  }

  String get _telefonoDestino =>
      (_albaran.destinatarioTelefono ?? '').replaceAll(RegExp(r'\s+'), '');

  String get _direccionDestino {
    final partes = [
      _albaran.destinatarioDireccion,
      _albaran.destinatarioCodigoPostal,
    ].where((parte) => parte != null && parte.trim().isNotEmpty);
    return partes.join(', ');
  }

  Future<void> _abrirEnlace(Uri uri, String error) async {
    final abierto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abierto && mounted) _mostrarAviso(error);
  }

  Future<void> _llamarDestinatario() async {
    if (_telefonoDestino.isEmpty) {
      _mostrarAviso('Este servicio no tiene teléfono del destinatario.');
      return;
    }
    await _abrirEnlace(
      Uri(scheme: 'tel', path: _telefonoDestino),
      'No se pudo abrir la llamada.',
    );
  }

  Future<void> _abrirMapa() async {
    if (_direccionDestino.isEmpty) {
      _mostrarAviso('Este servicio no tiene dirección del destinatario.');
      return;
    }
    final consulta = Uri.encodeComponent(_direccionDestino);
    await _abrirEnlace(
      Uri.parse('https://www.google.com/maps/search/?api=1&query=$consulta'),
      'No se pudo abrir el mapa.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final fecha = DateFormat('dd/MM/yyyy HH:mm').format(_albaran.fechaCreacion);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_albaran.numeroAlbaran),
        backgroundColor: colorScheme.primaryContainer,
      ),
      body: Stack(
        children: [
          IgnorePointer(
            ignoring: _cargando,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Entrega',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _albaran.destinatarioNombre?.isNotEmpty == true
                              ? _albaran.destinatarioNombre!
                              : 'Destinatario sin nombre',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _direccionDestino.isEmpty
                              ? 'Sin dirección'
                              : _direccionDestino,
                        ),
                        if (_telefonoDestino.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(_albaran.destinatarioTelefono!),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: _llamarDestinatario,
                                icon: const Icon(Icons.call),
                                label: const Text('Llamar'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: _abrirMapa,
                                icon: const Icon(Icons.map_outlined),
                                label: const Text('Mapa'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  color: colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _albaran.estadoEtiqueta,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text('Asignación: ${_fechaHora(_albaran.fechaAsignacion)}'),
                        if (_albaran.fechaIncidencia != null ||
                            (_albaran.incidencia != null &&
                                _albaran.incidencia!.isNotEmpty))
                          Text('Incidencia: ${_fechaHora(_albaran.fechaIncidencia)}'),
                        if (_albaran.fechaEntrega != null ||
                            _albaran.estado == 'entregado')
                          Text('Entrega: ${_fechaHora(_albaran.fechaEntrega)}'),
                        Text('Creación: $fecha'),
                        Text('Visitas realizadas: ${_albaran.numeroVisitas}'),
                        if (_albaran.mensajeroAsignadoEtiqueta != null)
                          Text('Asignado a: ${_albaran.mensajeroAsignadoEtiqueta}'),
                        if (_albaran.registradoPorEtiqueta != null)
                          Text(_albaran.registradoPorEtiqueta!),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _SeccionPlegable(
                  titulo: 'Remitente',
                  filas: [
                    _FilaDetalle('Nombre', _albaran.remitenteNombre),
                    _FilaDetalle('Dirección', _albaran.remitenteDireccion),
                    _FilaDetalle('C.P.', _albaran.remitenteCodigoPostal),
                    _FilaDetalle('Teléfono', _albaran.remitenteTelefono),
                    _FilaDetalle('Correo', _albaran.remitenteCorreo),
                  ],
                ),
                const SizedBox(height: 8),
                _SeccionPlegable(
                  titulo: 'Paquete',
                  filas: [
                    _FilaDetalle('Referencia', _albaran.numeroReferencia),
                    _FilaDetalle('Bultos', '${_albaran.numeroBultos}'),
                    _FilaDetalle('Servicio', _albaran.tipoServicio.etiqueta),
                    _FilaDetalle('Tipo', _albaran.tipoPaquete.etiqueta),
                    _FilaDetalle('Correo destinatario', _albaran.destinatarioCorreo),
                    _FilaDetalle('Incidencia', _albaran.incidencia),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _incidenciaController,
                  decoration: const InputDecoration(
                    labelText: 'Incidencia',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                if (_hayIncidencia)
                  OutlinedButton.icon(
                    onPressed: _tomarFotoRegistro,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Foto de Registro'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                if (!_hayIncidencia) ...[
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _nombreController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de quien recibe',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _idController,
                    decoration: const InputDecoration(
                      labelText: 'Documento de identidad',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  PadFirma(controller: _firmaController, altura: 180),
                ],
                if (_albaran.tieneFirma) ...[
                  const SizedBox(height: 24),
                  VistaFirma(firmaBase64: _albaran.firmaDestinatario),
                ],
                const SizedBox(height: 16),
                _GaleriaEvidencias(albaran: _albaran),
                const SizedBox(height: 12),
              ],
            ),
          ),
          if (_cargando)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x66FFFFFF),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!_hayIncidencia) ...[
                OutlinedButton.icon(
                  onPressed: _cargando
                      ? null
                      : () => _registrarVisita(entregado: false),
                  icon: const Icon(Icons.directions_walk),
                  label: const Text('Registrar visita'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: _cargando ? null : _guardarEntrega,
                  icon: const Icon(Icons.draw_outlined),
                  label: const Text('Guardar firma y marcar entregado'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ] else
                FilledButton.icon(
                  onPressed: _cargando ? null : _guardarIncidencia,
                  icon: const Icon(Icons.report_outlined),
                  label: const Text('Guardar incidencia'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GaleriaEvidencias extends StatelessWidget {
  const _GaleriaEvidencias({required this.albaran});

  final Albaran albaran;

  @override
  Widget build(BuildContext context) {
    final items = <Map<String, String>>[];
    final tiposIncluidos = <String>{};
    if (albaran.fotoDocumento != null) {
      items.add({
        'titulo': 'Documento de identidad',
        'imagen': albaran.fotoDocumento!,
      });
      tiposIncluidos.add('documento');
    }
    if (albaran.tieneFirma) {
      tiposIncluidos.add('firma');
    }
    for (final evidencia in albaran.evidencias) {
      if (evidencia.imagen == null) continue;
      if (evidencia.tipo == 'firma' || evidencia.tipo == 'documento') continue;
      final titulo = (evidencia.nota != null && evidencia.nota!.trim().isNotEmpty)
          ? evidencia.nota!
          : evidencia.etiqueta;
      items.add({'titulo': titulo, 'imagen': evidencia.imagen!});
    }

    if (items.isEmpty) {
      return const Text('Todavía no hay fotos de visita.');
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Evidencias',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        ...items.map((item) {
          final bytes = VistaFirma.decodificar(item['imagen']);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['titulo']!),
                const SizedBox(height: 6),
                if (bytes != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(bytes, fit: BoxFit.cover),
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _SeccionPlegable extends StatelessWidget {
  const _SeccionPlegable({required this.titulo, required this.filas});

  final String titulo;
  final List<_FilaDetalle> filas;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text(
          titulo,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        children: filas,
      ),
    );
  }
}

class _FilaDetalle extends StatelessWidget {
  const _FilaDetalle(this.etiqueta, this.valor);

  final String etiqueta;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    final estrecho = MediaQuery.sizeOf(context).width < 380;
    final textoValor = (valor == null || valor!.isEmpty) ? '—' : valor!;
    final estiloEtiqueta = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: Colors.grey.shade700,
        );
    final estiloValor = Theme.of(context).textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w500,
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: estrecho
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(etiqueta, style: estiloEtiqueta),
                const SizedBox(height: 2),
                Text(textoValor, style: estiloValor),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: Text(etiqueta, style: estiloEtiqueta),
                ),
                Expanded(
                  child: Text(textoValor, style: estiloValor),
                ),
              ],
            ),
    );
  }
}
