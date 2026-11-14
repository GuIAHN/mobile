import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

final _imports = RegExp(r'''(?:import|export)\s+['"]([^'"]+)['"]''');

Uri _resolve(File file, String path) =>
    path.startsWith('package:guiautomotriz_mobile/')
        ? Directory('lib')
            .absolute
            .uri
            .resolve(path.substring('package:guiautomotriz_mobile/'.length))
        : file.absolute.uri.resolve(path);

void main() {
  test('profile UI uses presentation state and shared contracts', () {
    final violations = <String>[];
    final widgets = [
      'account_profiles_card',
      'profile_switcher',
      'profile_selector_dialog',
      'second_profile_sheet',
      'profile_action_styles',
      'profile_label',
      'store_catalog_step',
      'store_summary_step',
      'store_catalog_helper',
    ];
    for (final name in widgets) {
      final file = File('lib/features/auth/presentation/widgets/$name.dart');
      final source = file.readAsStringSync();
      for (final match in _imports.allMatches(source)) {
        final target = _resolve(file, match.group(1)!).path;
        final features = RegExp(r'/features/([^/]+)/').firstMatch(target);
        if ((features != null && features.group(1) != 'auth') ||
            target.contains('/data/') ||
            target.contains('/network/')) {
          violations.add('${file.path}: ${match.group(1)}');
        }
      }
      if (source.contains('RepositoryProvider') ||
          source.contains('DataSource') ||
          source.contains('fromJson(') ||
          RegExp(r'\b(?:FutureProvider|StateNotifierProvider)\b')
              .hasMatch(source)) {
        violations.add('${file.path}: data/state implementation in widget');
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('auth and chat state do not construct data implementations', () {
    for (final feature in ['auth', 'chat']) {
      final file = File(
          'lib/features/$feature/presentation/providers/${feature}_provider${feature == 'chat' ? 's' : ''}.dart');
      for (final match in _imports.allMatches(file.readAsStringSync())) {
        expect(_resolve(file, match.group(1)!).path, isNot(contains('/data/')),
            reason: '${file.path}: ${match.group(1)}');
      }
    }
  });

  test('chat presentation accesses use cases instead of repositories', () {
    for (final file in Directory('lib/features/chat/presentation')
        .listSync(recursive: true)
        .whereType<File>()) {
      expect(file.readAsStringSync(),
          isNot(matches(r'\.(?:read|watch)\(\s*chatRepositoryProvider')),
          reason: file.path);
    }
  });

  test('photo draft state does not interpret transport errors', () {
    final source = File('lib/shared/photos/request_photos_controller.dart')
        .readAsStringSync();
    expect(source, isNot(contains('ErrorMapper')));
    expect(source, isNot(contains('package:dio/')));
  });

  test('profile setup contract cannot hide dependencies on features', () {
    for (final file in Directory('lib/shared/profile_setup')
        .listSync(recursive: true)
        .whereType<File>()) {
      for (final match in _imports.allMatches(file.readAsStringSync())) {
        expect(
            _resolve(file, match.group(1)!).path, isNot(contains('/features/')),
            reason: '${file.path}: ${match.group(1)}');
      }
    }
  });

  test(
      'profile presentation and orchestration do not perform HTTP or parse JSON',
      () {
    for (final path in [
      'lib/features/auth/presentation/providers/profiles_providers.dart',
      'lib/features/auth/presentation/providers/profile_switch_controller.dart',
      'lib/core/notifications/profile_notification_navigation.dart',
      'lib/features/auth/data/repositories/profiles_repository_impl.dart',
      'lib/features/chat/presentation/widgets/quote_input_dialog.dart',
      'lib/features/chat/presentation/widgets/edit_request_dialog.dart',
      'lib/features/home/presentation/widgets/spare_part_wizard/spare_part_wizard_page.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains('dio_client.dart')), reason: path);
      expect(source, isNot(contains('profile_dio_client_provider.dart')),
          reason: path);
      expect(source, isNot(contains('package:dio/')), reason: path);
      expect(source, isNot(contains('fromJson(')), reason: path);
      expect(source, isNot(contains('users/me/profiles')), reason: path);
    }
  });
}
