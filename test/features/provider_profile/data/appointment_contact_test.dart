import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/di/provider_profile_dependencies.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/user.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/account_status.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/exceptions.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/network/interceptors/logging_interceptor.dart';
import 'package:guiautomotriz_mobile/core/network/profile_dio_client_provider.dart';
import 'package:guiautomotriz_mobile/features/provider_profile/domain/usecases/get_appointment_contact_usecase.dart';
import 'package:mocktail/mocktail.dart';

class _MockDioClient extends Mock implements DioClient {}

void main() {
  const mechanic = User(
    id: 'account-1',
    email: 'test@example.invalid',
    name: 'Mecánico',
    role: UserRole.mechanic,
  );
  late _MockDioClient client;
  late GetAppointmentContactUseCase getContact;

  setUp(() {
    client = _MockDioClient();
    final container = ProviderContainer(
      overrides: [profileDioClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);
    getContact = container.read(getAppointmentContactUseCaseProvider);
  });

  Future<Response<Map<String, dynamic>>> request() =>
      client.get<Map<String, dynamic>>('mechanics/me',
          options: any(named: 'options'));

  void respond(Map<String, dynamic> fields) {
    when(request).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: 'mechanics/me'),
        statusCode: 200,
        data: {
          'id': 'profile-1',
          'userId': mechanic.id,
          'isWorkshop': false,
          ...fields,
        },
      ),
    );
  }

  test('uses fresh contact data and the role-specific document on every tap',
      () async {
    for (final prefix in ['V', 'E', 'J']) {
      final isWorkshop = prefix == 'J';
      final user =
          isWorkshop ? mechanic.copyWith(role: UserRole.workshop) : mechanic;
      respond({
        'isWorkshop': isWorkshop,
        'user': {'id': user.id, 'userType': user.role.value},
        'name': ' Pruebas & Cía. ',
        'email': 'citas+pruebas@example.invalid',
        'phone': isWorkshop ? ' 02120000001 ' : ' 04120000002 ',
        'identification': {'prefix': prefix, 'number': '001234567'},
      });
      final result = await getContact(user.copyWith(phone: '04240000003'));
      final contact = result.getOrElse(() => fail('Expected a contact'));
      expect(contact.name, 'Pruebas & Cía.');
      expect(contact.email, 'citas+pruebas@example.invalid');
      expect(contact.phone, isWorkshop ? '02120000001' : '04120000002');
      expect(contact.document, '$prefix-001234567');
      expect(contact.toString(), isNot(contains('001234567')));
      expect(contact.toString(), isNot(contains(contact.phone!)));
    }
    final options = verify(() => client.get<Map<String, dynamic>>(
          'mechanics/me',
          options: captureAny(named: 'options'),
        )).captured.cast<Options>();
    expect(options, hasLength(3));
    for (final option in options) {
      expect(option.extra?[LoggingInterceptor.sensitiveResponse], true);
      expect(option.extra?[LoggingInterceptor.sensitiveRequest], true);
    }
    verifyNoMoreInteractions(client);
  });

  test('keeps the prefix and only falls back when phone is absent', () async {
    final user = mechanic.copyWith(phone: '04220000004');
    respond({'phone': ' +58 414-0000005 '});
    final fresh = await getContact(user);
    expect(fresh.getOrElse(() => fail('Expected a contact')).phone,
        '+58 414-0000005');
    respond({});
    final fallback = await getContact(user);
    expect(
        fallback.getOrElse(() => fail('Expected a contact')).phone, user.phone);
  });

  test('omits cleared or malformed phones without reusing a stale value',
      () async {
    for (final phone in [null, '  ', 4120000001, 'not a phone']) {
      respond({'phone': phone});
      final result = await getContact(mechanic.copyWith(phone: '04120000001'));
      expect(result.getOrElse(() => fail('Expected a contact')).phone, isNull);
    }
  });

  test('never uses a RIF as a cédula and allows missing documents', () async {
    for (final identification in [
      null,
      {'prefix': 'J', 'number': '123456789'},
      {'prefix': 'V', 'number': '123?other'},
    ]) {
      respond({'name': ' ', 'identification': identification});
      final result = await getContact(mechanic);
      final contact = result.getOrElse(() => fail('Expected a contact'));
      expect(contact.name, mechanic.name);
      expect(contact.email, mechanic.email);
      expect(contact.document, isNull);
      expect(contact.phone, isNull);
    }
  });

  test('rejects an inconsistent account or role before using any data',
      () async {
    for (final fields in [
      {'userId': 'different'},
      {'isWorkshop': true},
      {
        'user': {'id': 'different', 'userType': 'MECHANIC'}
      },
      {
        'user': {'id': mechanic.id, 'userType': 'WORKSHOP'}
      },
    ]) {
      respond(fields);
      final result = await getContact(mechanic);
      expect(result.fold((e) => e, (_) => null), isA<ParseFailure>());
    }
  });

  test('does not request data for ineligible profiles', () async {
    for (final user in [
      mechanic.copyWith(role: UserRole.consumer),
      mechanic.copyWith(role: UserRole.store),
      mechanic.copyWith(approved: false),
      mechanic.copyWith(accountStatus: AccountStatus.inactive),
      mechanic.copyWith(accountStatus: AccountStatus.pendingDeletion),
    ]) {
      final result = await getContact(user);
      expect(result.fold((e) => e, (_) => null), isA<ForbiddenFailure>());
    }
    verifyZeroInteractions(client);
  });

  test('maps a timeout to a failure instead of reusing previous data',
      () async {
    respond({});
    expect((await getContact(mechanic)).isRight(), isTrue);
    when(request).thenThrow(const TimeoutException());
    final result = await getContact(mechanic);
    expect(result.fold((e) => e, (_) => null), isA<TimeoutFailure>());
  });
}
