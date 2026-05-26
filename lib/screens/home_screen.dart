import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../repositories/albaran_repository.dart';
import '../services/auth_service.dart';
import 'gestionar_usuarios_screen.dart';
import 'lista_albaranes_screen.dart';
import 'nuevo_albaran_screen.dart';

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
        title: const Text('Albarán de paquetes'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () => _cerrarSesion(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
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
            const SizedBox(height: 16),
            Icon(
              Icons.local_shipping,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Recepción y entrega',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Registre paquetes con albarán electrónico. Los datos se guardan en el servidor (Render) para facturación por cliente.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            const Spacer(),
            if (usuario.esAdministrador) ...[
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
              const SizedBox(height: 12),
            ],
            FilledButton.icon(
              onPressed: () => _abrirNuevo(context),
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Nuevo albarán'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ListaAlbaranesScreen(repository: repository),
                  ),
                );
              },
              icon: const Icon(Icons.list_alt),
              label: const Text('Ver albaranes'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => _mostrarInfoServidor(context),
              icon: const Icon(Icons.cloud_outlined),
              label: const Text('URL del servidor'),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}
