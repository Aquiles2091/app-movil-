import 'package:flutter/material.dart';
import 'package:signature/signature.dart';

/// Área de firma manuscrita con el dedo o el lápiz.
class PadFirma extends StatelessWidget {
  const PadFirma({
    super.key,
    required this.controller,
    this.altura = 180,
  });

  final SignatureController controller;
  final double altura;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.draw_outlined, size: 20),
            const SizedBox(width: 8),
            Text(
              'Firma del destinatario',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: controller.clear,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Borrar'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: altura,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade400, width: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Signature(
              controller: controller,
              backgroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Firme dentro del recuadro con el dedo',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade700,
              ),
        ),
      ],
    );
  }
}
