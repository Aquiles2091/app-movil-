import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../repositories/albaran_repository.dart';
import '../services/auth_service.dart';
import '../services/seguimiento_gps.dart';
import 'detalle_albaran_screen.dart';
import 'escaner_codigo_screen.dart';
import 'gestionar_usuarios_screen.dart';
import 'lista_albaranes_screen.dart';
import 'nuevo_albaran_screen.dart';
import 'resumen_entrega_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.repository,
    required this.authService,
  });

  final AlbaranRepository repository;
  final AuthService authService;

  Future<void> _abrirNuevo(BuildContext context) async {
    final usuario = authService.usuarioActual;
    if (usuario == null) return;

    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NuevoAlbaranScreen(
          repository: repository,
          usuario: usuario,
        ),
      ),
    );
  }

  Future<void> _abrirAlbaranPorNumero(
    BuildContext context,
    String codigo,
  ) async {
    final usuario = authService.usuarioActual;
    if (usuario == null) return;

    try {
      final albaran = await repository.buscarPorNumero(codigo);
      if (!context.mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => albaran.estado == 'entregado'
              ? ResumenEntregaScreen(
                  albaran: albaran,
                  repository: repository,
                )
              : DetalleAlbaranScreen(
                  albaran: albaran,
                  repository: repository,
                  usuario: usuario,
                ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se encontró el albarán: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  Future<void> _escanearAlbaran(BuildContext context) async {
    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const EscanerCodigoScreen(
          titulo: 'Escanear albarán',
        ),
      ),
    );
    if (codigo == null || !context.mounted) return;
    await _abrirAlbaranPorNumero(context, codigo);
  }

  Future<void> _introducirAlbaran(BuildContext context) async {
    final controller = TextEditingController();
    final codigo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Número de albarán'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            hintText: 'ALB-00000001',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (valor) => Navigator.pop(ctx, valor.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Abrir'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (codigo == null || codigo.isEmpty || !context.mounted) return;
    await _abrirAlbaranPorNumero(context, codigo);
  }

  Future<void> _cerrarSesion(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Desea salir de su cuenta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      await SeguimientoGps.instancia.detener();
      await authService.logout();
    }
  }

  Future<void> _mostrarInfoServidor(BuildContext context) async {
    final url = repository.urlServidor;
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Servidor (Render)'),
        content: SelectableText(
          'Los albaranes se guardan en PostgreSQL vía esta API.\n'
          'La app de facturación usa la misma URL:\n\n$url',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: url));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('URL copiada al portapapeles')),
              );
            },
            child: const Text('Copiar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final usuario = authService.usuarioActual!;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 68,
        titleSpacing: 12,
        backgroundColor: Theme.of(context).colorScheme.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        title: Row(
          children: [
            Image.asset(
              'assets/logo_pulido_express_barra.png',
              height: 46,
              fit: BoxFit.contain,
              semanticLabel: 'Pulido Express',
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Pulido Express Logistica SL',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () => _cerrarSesion(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(
                    usuario.esAdministrador
                        ? Icons.admin_panel_settings
                        : Icons.delivery_dining,
                  ),
                ),
                title: Text(usuario.nombre),
                subtitle: Text(usuario.etiquetaDetalle),
              ),
            ),
            if (!usuario.esAdministrador) ...[
              const SizedBox(height: 12),
              const _AvisoSeguimiento(),
            ],
            const SizedBox(height: 20),
            Text(
              usuario.esAdministrador ? 'Oficina en ruta' : 'Tus entregas de hoy',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              usuario.esAdministrador
                  ? 'Consulta los albaranes, escanéalos o da de alta uno nuevo.'
                  : 'Abre Mis servicios o escanea el albarán del paquete.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ListaAlbaranesScreen(
                      repository: repository,
                      usuario: usuario,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.list_alt),
              label: Text(usuario.esAdministrador ? 'Ver albaranes' : 'Mis servicios'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: () => _escanearAlbaran(context),
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Escanear albarán'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _introducirAlbaran(context),
              icon: const Icon(Icons.pin_outlined),
              label: const Text('Introducir número de albarán'),
            ),
            if (usuario.esAdministrador) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _abrirNuevo(context),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Nuevo albarán'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const GestionarUsuariosScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.group_add),
                label: const Text('Gestionar mensajeros'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _mostrarInfoServidor(context),
                icon: const Icon(Icons.cloud_outlined),
                label: const Text('URL del servidor'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AvisoSeguimiento extends StatefulWidget {
  const _AvisoSeguimiento();

  @override
  State<_AvisoSeguimiento> createState() => _AvisoSeguimientoState();
}

class _AvisoSeguimientoState extends State<_AvisoSeguimiento> {
  final _gps = SeguimientoGps.instancia;

  @override
  void initState() {
    super.initState();
    _gps.addListener(_refrescar);
    _gps.iniciar();
  }

  @override
  void dispose() {
    _gps.removeListener(_refrescar);
    super.dispose();
  }

  void _refrescar() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final color = _gps.activo
        ? const Color(0xFF2E7D32)
        : Theme.of(context).colorScheme.primary;
    return Card(
      child: ListTile(
        leading: Icon(
          _gps.activo ? Icons.gps_fixed : Icons.gps_not_fixed,
          color: color,
        ),
        title: Text(_gps.activo ? 'Seguimiento GPS activo' : 'Seguimiento GPS'),
        subtitle: Text(_gps.mensaje),
      ),
    );
  }
}
