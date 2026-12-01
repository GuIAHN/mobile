import 'package:flutter/material.dart';
import '../domain/enums/part_type.dart';
import 'app_icons.dart';

extension PartTypeVisuals on PartType {
  /// Icono representativo del tipo.
  IconData get icon {
    switch (this) {
      case PartType.performance:
        return AppIcons.partPerformance;
      case PartType.original:
        return AppIcons.partOriginal;
      case PartType.generic:
        return AppIcons.partGeneric;
      case PartType.used:
        return AppIcons.partUsed;
    }
  }
}
