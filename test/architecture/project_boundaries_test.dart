import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

String? featureOf(String path) =>
    RegExp(r'/features/([^/]+)/').firstMatch(path)?.group(1);
void main() {
  test(
      'every feature and shared module respects project boundaries without exceptions',
      () {
    final root = Directory('lib').absolute.uri;
    final violations = <String>[];
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))) {
      final source = file.readAsStringSync();
      for (final match in RegExp(
              r'''^\s*(?:import|export|part(?:\s+of)?)\s+['"]([^'"]+)['"]''',
              multiLine: true)
          .allMatches(source)) {
        final uri = match.group(1)!;
        if (uri.startsWith('dart:') ||
            uri.startsWith('package:') &&
                !uri.startsWith('package:guiautomotriz_mobile/')) {
          continue;
        }
        final target = uri.startsWith('package:guiautomotriz_mobile/')
            ? root
                .resolve(uri.substring('package:guiautomotriz_mobile/'.length))
            : file.absolute.uri.resolve(uri);
        if (!File.fromUri(target).existsSync()) {
          violations.add('${file.path}: missing $uri');
        }
        final originFeature = featureOf(file.absolute.path);
        final targetFeature = featureOf(target.path);
        if (originFeature != null &&
            targetFeature != null &&
            originFeature != targetFeature) {
          violations.add('${file.path}: feature $targetFeature');
        }
        if (file.path.startsWith('lib/core/') &&
            targetFeature != null &&
            !['lib/core/composition/', 'lib/core/di/', 'lib/core/router/']
                .any(file.path.startsWith)) {
          violations
              .add('${file.path}: core imports a feature outside composition');
        }
        if (file.path.startsWith('lib/shared/') && targetFeature != null) {
          violations.add('${file.path}: shared imports feature');
        }
        if (file.path.contains('/presentation/') &&
            ['/data/', '/network/', '/storage/'].any(target.path.contains)) {
          violations.add('${file.path}: presentation imports infrastructure');
        }
      }
      if (file.path.contains('/presentation/')) {
        final directRepository =
            RegExp(r'\b(?:_?\w*[Rr]epository|repo)\.\w+\s*\(');
        if (RegExp(
                r'ref\.(?:read|watch)\(\s*\w*[Rr]epositoryProvider\s*\)\.\w+\s*\(')
            .hasMatch(source)) {
          violations.add('${file.path}: direct repository-provider call');
        }
        if (directRepository.hasMatch(source)) {
          violations.add('${file.path}: repository invoked without use case');
        }
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
