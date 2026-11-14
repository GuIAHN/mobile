import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'seller feature uses clean layers and shared contracts without feature imports',
      () {
    final violations = <String>[];
    for (final file in Directory('lib/features/store_sellers')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final source = file.readAsStringSync();
      for (final match in RegExp(r'''(?:import|export)\s+['"]([^'"]+)['"]''')
          .allMatches(source)) {
        final path = match.group(1)!;
        final target = path.startsWith('package:guiautomotriz_mobile/')
            ? Directory('lib')
                .absolute
                .uri
                .resolve(path.substring('package:guiautomotriz_mobile/'.length))
            : file.absolute.uri.resolve(path);
        final feature =
            RegExp(r'/features/([^/]+)/').firstMatch(target.path)?.group(1);
        if (feature != null && feature != 'store_sellers') {
          violations.add('${file.path}: cross-feature $path');
        }
        if (file.path.contains('/presentation/') &&
            (target.path.contains('/data/') ||
                target.path.contains('/network/'))) {
          violations.add('${file.path}: infrastructure $path');
        }
        if (file.path.contains('/domain/') &&
            (path.startsWith('package:flutter') ||
                path.startsWith('package:dio') ||
                target.path.contains('/data/'))) {
          violations.add('${file.path}: impure domain $path');
        }
      }
      if (file.path.contains('/widgets/') &&
          RegExp(r'\b(?:FutureProvider|StateNotifierProvider|fromJson)\b')
              .hasMatch(source)) {
        violations.add('${file.path}: state/data in widget');
      }
    }
    for (final file in Directory('lib/shared/store_sellers')
        .listSync(recursive: true)
        .whereType<File>()) {
      expect(file.readAsStringSync(), isNot(contains('features/')));
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
