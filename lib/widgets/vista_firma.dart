import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Muestra la firma guardada (PNG en base64) o un aviso si no hay firma.
class VistaFirma extends StatelessWidget {
  const VistaFirma({
    super.key,
    required this.firmaBase64,
    this.altura = 200,
  });

  final String? firmaBase64;
  final double altura;

  static Uint8List? decodificar(String? base64) {
    if (base64 == null || base64.isEmpty) return null;
    try {
      final limpio = base64.contains(',') ? base64.split(',').last : base64;
      return base64Decode(limpio);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = decodificar(firmaBase64);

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
          ],
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          height: altura,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade400),
          ),
          child: bytes == null
              ? Center(
                  child: Text(
                    'Sin firma registrada',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                  ),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: altura,
                  ),
                ),
        ),
      ],
    );
  }
}
