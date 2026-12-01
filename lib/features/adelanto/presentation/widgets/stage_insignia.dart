import 'package:flutter/material.dart';

import '../../../../data/models/etapa_model.dart';

class StageInsignia extends StatelessWidget {
  const StageInsignia({super.key, required this.etapa, this.size = 88});

  final EtapaModel etapa;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = etapa.insigniaAsset;
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(
        Icons.explore_outlined,
        size: size * 0.5,
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
    );

    if (asset == null || asset.isEmpty) return placeholder;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
  }
}
