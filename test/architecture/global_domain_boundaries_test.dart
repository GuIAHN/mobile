import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('all domain roots remain transitively independent from UI and data', () {
    final root = Directory('lib').absolute.uri;
    final edges = <String, List<String>>{};
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))) {
      edges[file.absolute.uri.toString()] =
          RegExp(r'''(?:import|export)\s+['"]([^'"]+)['"]''')
              .allMatches(file.readAsStringSync())
              .map((match) {
        final path = match.group(1)!;
        if (path.startsWith('package:guiautomotriz_mobile/')) {
          return root
              .resolve(path.substring('package:guiautomotriz_mobile/'.length))
              .toString();
        }
        return path.startsWith('package:') || path.startsWith('dart:')
            ? path
            : file.absolute.uri.resolve(path).toString();
      }).toList();
    }
    final violations = <String>[];
    for (final origin
        in edges.keys.where((path) => path.contains('/domain/'))) {
      final pending = [origin];
      final visited = <String>{};
      for (var index = 0; index < pending.length; index++) {
        final node = pending[index];
        if (!visited.add(node)) continue;
        for (final target in edges[node] ?? <String>[]) {
          if (target.startsWith('package:flutter') ||
              target.startsWith('package:dio') ||
              target.contains('/presentation/') ||
              target.contains('/data/')) {
            violations.add('$origin → $target');
          } else if (edges.containsKey(target)) {
            pending.add(target);
          }
        }
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
