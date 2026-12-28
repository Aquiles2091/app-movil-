import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/aviso_sonoro.dart';
import '../services/permisos_app.dart';

/// Pantalla de cámara para leer códigos de barras o QR.
class EscanerCodigoScreen extends StatefulWidget {
  const EscanerCodigoScreen({super.key, this.titulo = 'Escanear código'});

  final String titulo;

  @override
  State<EscanerCodigoScreen> createState() => _EscanerCodigoScreenState();
}

class _EscanerCodigoScreenState extends State<EscanerCodigoScreen> {
  MobileScannerController? _controller;
  bool _yaDetectado = false;
  bool _preparando = true;
  String? _errorCamara;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _abrirCamara());
  }

  Future<void> _abrirCamara() async {
    final anterior = _controller;
    setState(() {
      _preparando = true;
      _errorCamara = null;
      _controller = null;
    });
    await anterior?.dispose();

    final permitida = await PermisosApp.asegurarCamara();
    if (!mounted) return;
    if (!permitida) {
      setState(() {
        _preparando = false;
        _errorCamara =
            'Permite el acceso a la cámara para escanear el albarán.';
      });
      return;
    }

    // Espera a que se cierre el diálogo del sistema antes de abrir la cámara.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;

    final controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
    setState(() {
      _controller = controller;
      _preparando = false;
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_yaDetectado) return;
    for (final codigo in capture.barcodes) {
      final valor = codigo.rawValue?.trim();
      if (valor != null && valor.isNotEmpty) {
        _yaDetectado = true;
        await AvisoSonoro.beep();
        if (mounted) Navigator.pop(context, valor);
        return;
      }
    }
  }

  String _mensajeError(MobileScannerException error) {
    final detalle = error.errorDetails?.message;
    if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
      return 'Permite el acceso a la cámara para escanear el albarán.';
    }
    if (detalle != null && detalle.isNotEmpty) {
      return 'No se pudo abrir la cámara. $detalle';
    }
    return 'No se pudo abrir la cámara. Vuelve a intentarlo o introduce el número de albarán.';
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titulo),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          if (controller != null) ...[
            IconButton(
              icon: ValueListenableBuilder(
                valueListenable: controller,
                builder: (context, state, child) {
                  switch (state.torchState) {
                    case TorchState.on:
                      return const Icon(Icons.flash_on);
                    case TorchState.off:
                    default:
                      return const Icon(Icons.flash_off);
                  }
                },
              ),
              onPressed: () => controller.toggleTorch(),
            ),
            IconButton(
              icon: const Icon(Icons.cameraswitch),
              onPressed: () => controller.switchCamera(),
            ),
          ],
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (controller != null && _errorCamara == null)
            MobileScanner(
              controller: controller,
              onDetect: _onDetect,
              errorBuilder: (context, error, child) {
                return _AvisoCamara(
                  mensaje: _mensajeError(error),
                  onReintentar: _abrirCamara,
                );
              },
            )
          else if (_errorCamara != null)
            _AvisoCamara(
              mensaje: _errorCamara!,
              onReintentar: _abrirCamara,
            ),
          if (_preparando)
            const ColoredBox(
              color: Colors.black,
              child: Center(child: CircularProgressIndicator()),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black54,
              padding: const EdgeInsets.all(16),
              child: const Text(
                'Apunta al código de barras o QR del paquete',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AvisoCamara extends StatelessWidget {
  const _AvisoCamara({
    required this.mensaje,
    required this.onReintentar,
  });

  final String mensaje;
  final VoidCallback onReintentar;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Colors.white,
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                mensaje,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onReintentar,
                child: const Text('Permitir cámara'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Volver'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
