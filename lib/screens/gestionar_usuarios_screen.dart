import 'package:flutter/material.dart';

import '../models/rol_usuario.dart';
import '../models/usuario.dart';
import '../repositories/usuario_repository.dart';

class GestionarUsuariosScreen extends StatefulWidget {
  const GestionarUsuariosScreen({super.key});

  @override
  State<GestionarUsuariosScreen> createState() =>
      _GestionarUsuariosScreenState();
}

class _GestionarUsuariosScreenState extends State<GestionarUsuariosScreen> {
  final _formKey = GlobalKey<FormState>();
  final _numeroController = TextEditingController();
  final _nombreController = TextEditingController();
  final _passwordController = TextEditingController();
  final _password2Controller = TextEditingController();
  final _repo = UsuarioRepository();

  RolUsuario _rol = RolUsuario.mensajero;
  bool _creando = false;
  bool _obscure = true;
  List<Usuario> _usuarios = [];

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
  }

  Future<void> _cargarUsuarios() async {
    final lista = await _repo.listarTodos();
    if (!mounted) return;
    setState(() {
      _usuarios = lista;
    });
  }

  Future<void> _crearUsuario() async {
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _password2Controller.text) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Las contraseñas no coinciden'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
      return;
    }
    setState(() => _creando = true);
    try {
      await _repo.crear(
        numeroMensajero: _numeroController.text,
        nombre: _nombreController.text,
        password: _passwordController.text,
        rol: _rol,
      );
      if (!mounted) return;
      _numeroController.clear();
      _nombreController.clear();
      _passwordController.clear();
      _password2Controller.clear();
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      await _cargarUsuarios();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Usuario creado correctamente'),
          backgroundColor: Colors.green.shade700,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo crear el usuario: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _creando = false);
      }
    }
  }

  @override
  void dispose() {
    _numeroController.dispose();
    _nombreController.dispose();
    _passwordController.dispose();
    _password2Controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestionar mensajeros'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Crear nuevo usuario',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Solo visible para administradores. El usuario será el número único de mensajero.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _numeroController,
                  decoration: const InputDecoration(
                    labelText: 'Número de mensajero / usuario',
                    hintText: 'Ej. MSG002',
                    prefixIcon: Icon(Icons.badge_outlined),
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.characters,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<RolUsuario>(
                  initialValue: _rol,
                  decoration: const InputDecoration(
                    labelText: 'Rol',
                    border: OutlineInputBorder(),
                  ),
                  items: RolUsuario.values
                      .map(
                        (r) => DropdownMenuItem(
                          value: r,
                          child: Text(r.etiqueta),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _rol = v);
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure ? Icons.visibility_off : Icons.visibility,
                      ),
                      onPressed: () =>
                          setState(() => _obscure = !_obscure),
                    ),
                  ),
                  obscureText: _obscure,
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _password2Controller,
                  decoration: const InputDecoration(
                    labelText: 'Repetir contraseña',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock_reset),
                  ),
                  obscureText: _obscure,
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _creando ? null : _crearUsuario,
                  icon: _creando
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(_creando ? 'Creando...' : 'Crear usuario'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Usuarios existentes',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (_usuarios.isEmpty)
            const Text('No hay usuarios registrados aún.')
          else
            ..._usuarios.map((u) {
              return ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(u.nombre),
                subtitle: Text('${u.rol.etiqueta} · ${u.numeroMensajero}'),
              );
            }),
        ],
      ),
    );
  }
}

