import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:guiautomotriz_mobile/core/domain/entities/store_seller.dart';
import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:guiautomotriz_mobile/core/error/failures.dart';
import 'package:guiautomotriz_mobile/core/error/error_mapper.dart';
import 'package:guiautomotriz_mobile/core/network/dio_client.dart';
import 'package:guiautomotriz_mobile/core/storage/secure_storage.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/data/datasources/store_sellers_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/data/datasources/seller_selection_local_datasource.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/data/repositories/store_sellers_repository_impl.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/domain/entities/seller_owner.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/domain/repositories/store_sellers_repository.dart';
import 'package:guiautomotriz_mobile/features/store_sellers/domain/usecases/store_sellers_usecases.dart';
import 'package:guiautomotriz_mobile/features/chat/data/datasources/chat_remote_datasource.dart';
import 'package:guiautomotriz_mobile/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:guiautomotriz_mobile/features/chat/domain/usecases/create_quote_usecase.dart';

class Client extends Mock implements DioClient {}

class Repository extends Mock implements StoreSellersRepository {}

Response<T> response<T>(T data) =>
    Response(requestOptions: RequestOptions(path: ''), data: data);
DioException rejection(String reason,
    {int status = 422, bool wrapped = false}) {
  final body = {'reason': reason, 'message': 'server message'};
  return DioException(
      requestOptions: RequestOptions(path: ''),
      type: DioExceptionType.badResponse,
      response: Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: status,
          data: wrapped ? {'data': body} : body));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Client client;
  late SecureStorage storage;
  late StoreSellersRepositoryImpl sellers;
  const owner = SellerOwner('account', 'store');
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    client = Client();
    storage = SecureStorage();
    sellers = StoreSellersRepositoryImpl(StoreSellersRemoteDataSource(client),
        SellerSelectionLocalDataSource(storage));
  });
  test('CRUD follows the real seller API and trims names before sending',
      () async {
    when(() => client.get<List<dynamic>>('stores/me/sellers'))
        .thenAnswer((_) async => response<List<dynamic>>([
              {'id': 's', 'name': 'Ana'}
            ]));
    when(() => client.post<Map<String, dynamic>>('stores/me/sellers',
            data: any(named: 'data')))
        .thenAnswer((_) async =>
            response<Map<String, dynamic>>({'id': 's', 'name': 'Ana'}));
    when(() => client.patch<Map<String, dynamic>>('stores/me/sellers/s',
            data: any(named: 'data')))
        .thenAnswer((_) async =>
            response<Map<String, dynamic>>({'id': 's', 'name': 'Ana María'}));
    when(() => client.delete('stores/me/sellers/s'))
        .thenAnswer((_) async => response({}));
    final list = await GetStoreSellersUseCase(sellers)();
    expect(list.getOrElse(() => []).single.name, 'Ana');
    expect(
        (await SaveStoreSellerUseCase(sellers)('  Ana  ')).isRight(), isTrue);
    expect(
        (await SaveStoreSellerUseCase(sellers)(' Ana María ', id: 's'))
            .isRight(),
        isTrue);
    verify(() => client.post<Map<String, dynamic>>('stores/me/sellers',
        data: {'name': 'Ana'})).called(1);
    verify(() => client.patch<Map<String, dynamic>>('stores/me/sellers/s',
        data: {'name': 'Ana María'})).called(1);
    await sellers.select(owner, 's');
    expect((await RemoveStoreSellerUseCase(sellers)(owner, 's')).isRight(),
        isTrue);
    expect((await sellers.selected(owner)).getOrElse(() => 'error'), isNull);
  });
  test('validates 1–60 characters without writing invalid names', () async {
    for (final value in [' ', 'a' * 61]) {
      expect((await SaveStoreSellerUseCase(sellers)(value)).isLeft(), isTrue);
    }
    verifyNever(() =>
        client.post<Map<String, dynamic>>(any(), data: any(named: 'data')));
    when(() => client.post<Map<String, dynamic>>('stores/me/sellers',
            data: any(named: 'data')))
        .thenAnswer((_) async =>
            response<Map<String, dynamic>>({'id': 's', 'name': 'a' * 60}));
    expect((await SaveStoreSellerUseCase(sellers)('a' * 60)).isRight(), isTrue);
  });
  for (final reason in SellerFailureReason.values) {
    final apiReason = {
      SellerFailureReason.nameTaken: 'SELLER_NAME_TAKEN',
      SellerFailureReason.limitReached: 'SELLER_LIMIT_REACHED',
      SellerFailureReason.notAvailable: 'SELLER_NOT_AVAILABLE',
      SellerFailureReason.locked: 'SELLER_LOCKED'
    }[reason]!;
    for (final wrapped in [false, true]) {
      test('$apiReason maps to a useful typed failure (wrapped=$wrapped)', () {
        final failure = ErrorMapper.map(rejection(apiReason, wrapped: wrapped));
        expect(failure, isA<SellerFailure>());
        expect((failure as SellerFailure).reason, reason);
        expect(failure.message, isNot(contains('server message')));
      });
    }
  }
  test(
      'phone choice is isolated by account/store, survives reread and clears on logout',
      () async {
    await sellers.select(owner, 's');
    expect(
        await SecureStorage().getSelectedStoreSeller('account', 'store'), 's');
    expect(
        (await sellers.selected(const SellerOwner('other', 'store')))
            .getOrElse(() => 'error'),
        isNull);
    expect(
        (await sellers.selected(const SellerOwner('account', 'other')))
            .getOrElse(() => 'error'),
        isNull);
    await storage.clearTokens();
    expect(await storage.getSelectedStoreSeller('account', 'store'), isNull);
  });
  test('logout clears an in-flight preference write', () async {
    final save = storage.setSelectedStoreSeller('account', 'store', 's');
    final logout = storage.clearTokens();
    await Future.wait([save, logout]);
    expect(await storage.getSelectedStoreSeller('account', 'store'), isNull);
  });
  test(
      'a late picker response cannot restore selection after profile/session changed',
      () async {
    final repository = Repository();
    when(repository.list).thenAnswer(
        (_) async => const Right([StoreSeller(id: 's', name: 'Ana')]));
    final result = await SelectPhoneSellerUseCase(repository,
        isCurrent: (_) => false)(owner, 's');
    expect(result.isLeft(), isTrue);
    verifyNever(() => repository.select(owner, 's'));
  });
  test(
      'assignment sends sellerId null explicitly and preserves phone preference',
      () async {
    await sellers.select(owner, 's');
    when(() => client.patch('offers/o/seller', data: any(named: 'data')))
        .thenAnswer((_) async => response({'offerId': 'o', 'sellerId': null}));
    expect(
        (await AssignOfferSellerUseCase(sellers)('o', null)).isRight(), isTrue);
    verify(() => client.patch('offers/o/seller', data: {'sellerId': null}))
        .called(1);
    expect((await sellers.selected(owner)).getOrElse(() => null), 's');
  });
  test(
      'new INQUIRY uses phone choice; invalid seller clears it without retrying POST',
      () async {
    await sellers.select(owner, 's');
    final chat = ChatRepositoryImpl(
        remoteDataSource: ChatRemoteDataSource(client, () => 'account'),
        getCurrentRole: () => UserRole.store);
    final create = CreateQuoteUseCase(chat,
        sellerSelection: SelectedSellerUseCase(sellers, () async => owner));
    when(() => client.post('offers', data: any(named: 'data')))
        .thenThrow(rejection('SELLER_NOT_AVAILABLE'));
    final result = await create(threadId: 'r', searchMatchId: 'match');
    expect(result.fold((f) => (f as SellerFailure).reason, (_) => null),
        SellerFailureReason.notAvailable);
    verify(() => client.post('offers',
        data: {'searchMatchId': 'match', 'sellerId': 's'})).called(1);
    expect((await sellers.selected(owner)).getOrElse(() => 'error'), isNull);
    verifyNever(() =>
        client.post('conversations/from-offer', data: any(named: 'data')));
    when(() => client.post('offers', data: any(named: 'data')))
        .thenAnswer((_) async => response({
              'id': 'o',
              'conversationId': 'c',
              'status': 'INQUIRY',
              'createdAt': '2026-11-13T00:00:00Z'
            }));
    expect((await create(threadId: 'r', searchMatchId: 'match')).isRight(),
        isTrue);
    verify(() => client.post('offers', data: {'searchMatchId': 'match'}))
        .called(1);
  });
  test('late unavailable result never clears a newer phone choice', () async {
    await sellers.select(owner, 'old');
    final selection = SelectedSellerUseCase(sellers, () async => owner);
    final captured = (await selection.forNewOffer()).getOrElse(() => null)!;
    await sellers.select(owner, 'new');
    await selection.discard(captured);
    expect((await sellers.selected(owner)).getOrElse(() => null), 'new');
  });
  test('a workshop context never applies a saved store seller', () async {
    await sellers.select(owner, 's');
    final selected =
        await SelectedSellerUseCase(sellers, () async => null).forNewOffer();
    expect(selected.getOrElse(() => throw StateError('failed')), isNull);
    expect((await sellers.selected(owner)).getOrElse(() => null), 's');
  });
  test(
      'flat inbox sellers preserve each sale identity and stay private to store',
      () async {
    final sellers = [
      {'id': 'ana', 'name': 'Ana', 'deleted': false},
      {'id': 'beto', 'name': 'Beto', 'deleted': false},
      {'id': 'old', 'name': 'Anterior', 'deleted': true},
      null,
    ];
    when(() => client.get(any())).thenAnswer((_) async => response({
          'items': [
            for (var i = 0; i < sellers.length; i++)
              {
                'id': 'r$i',
                'createdAt': '2026-11-13T00:00:00Z',
                'hasOffer': true,
                'offerId': 'o$i',
                'offerStatus': 'DELIVERED',
                'seller': sellers[i],
              }
          ]
        }));
    final source = ChatRemoteDataSource(client, () => 'account');
    final store =
        await source.getChatThreads(UserRole.store, statusFilter: 'DELIVERED');
    expect(
        store.threads.map((t) => t.seller?.id), ['ana', 'beto', 'old', null]);
    expect(store.threads.map((t) => t.seller?.name),
        ['Ana', 'Beto', 'Anterior', null]);
    expect(store.threads[2].seller?.deleted, isTrue);
    expect(store.threads.every((t) => !t.canChangeSeller), isTrue);
    final consumer = await source.getChatThreads(UserRole.consumer);
    expect(consumer.threads.every((t) => t.seller == null), isTrue);
  });

  test('myOffer seller and lock action are parsed only for store requests',
      () async {
    final payload = {
      'id': 'r',
      'createdAt': '2026-11-13T00:00:00Z',
      'myOffer': {
        'id': 'o',
        'status': 'DELIVERED',
        'seller': {'id': 's', 'name': 'Ana', 'deleted': true}
      },
      'actions': {'canChangeSeller': false}
    };
    when(() => client.get(any())).thenAnswer((_) async => response({
          'items': [payload]
        }));
    final source = ChatRemoteDataSource(client, () => 'account');
    final store = await source.getChatThreads(UserRole.store);
    expect(store.threads.single.seller?.id, 's');
    expect(store.threads.single.seller?.name, 'Ana');
    expect(store.threads.single.seller?.deleted, isTrue);
    expect(store.threads.single.canChangeSeller, isFalse);
    final consumer = await source.getChatThreads(UserRole.consumer);
    expect(consumer.threads.single.seller, isNull);
    expect(consumer.threads.single.canChangeSeller, isFalse);
  });
}
