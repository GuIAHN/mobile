import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/di/store_sellers_dependencies.dart';
import '../../../../core/domain/entities/store_seller.dart';
import '../../../../core/error/failures.dart';
export '../../../../core/di/store_sellers_dependencies.dart';

final storeSellersProvider =
    FutureProvider.autoDispose<List<StoreSeller>>((ref) async {
  final owner = await ref.watch(sellerOwnerProvider.future);
  if (owner == null) throw const ForbiddenFailure();
  final result = await ref.watch(getStoreSellersUseCaseProvider)();
  return result.fold((f) => throw f, (value) => value);
}, dependencies: [sellerOwnerProvider, getStoreSellersUseCaseProvider]);

final phoneSellerProvider = FutureProvider.autoDispose<String?>((ref) async {
  final result = await ref.watch(selectedSellerUseCaseProvider).forNewOffer();
  return result.fold((f) => throw f, (value) => value?.sellerId);
}, dependencies: [selectedSellerUseCaseProvider]);

final storeSellersControllerProvider =
    StateNotifierProvider.autoDispose<StoreSellersController, AsyncValue<void>>(
        (ref) => StoreSellersController(ref),
        dependencies: [
      sellerOwnerProvider,
      saveStoreSellerUseCaseProvider,
      removeStoreSellerUseCaseProvider,
      selectPhoneSellerUseCaseProvider,
      assignOfferSellerUseCaseProvider,
      selectedSellerUseCaseProvider,
      storeSellersProvider,
      phoneSellerProvider
    ]);

class StoreSellersController extends StateNotifier<AsyncValue<void>> {
  StoreSellersController(this.ref) : super(const AsyncData(null));
  final Ref ref;
  Future<bool> _run(Future<Failure?> Function() action) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    try {
      if (await ref.read(sellerOwnerProvider.future) == null) {
        throw const ForbiddenFailure();
      }
      if (!mounted) return false;
      final failure = await action();
      if (!mounted) return false;
      if (failure is! ValidationFailure) {
        ref.invalidate(storeSellersProvider);
        ref.invalidate(phoneSellerProvider);
      }
      if (failure != null) throw failure;
      state = const AsyncData(null);
      return true;
    } catch (e, stack) {
      if (mounted) state = AsyncError(e, stack);
      return false;
    }
  }

  Future<bool> save(String name, {String? id}) => _run(() async =>
      (await ref.read(saveStoreSellerUseCaseProvider)(name, id: id))
          .fold((f) => f, (_) => null));
  Future<bool> remove(String id) => _run(() async {
        final owner = (await ref.read(sellerOwnerProvider.future))!;
        return (await ref.read(removeStoreSellerUseCaseProvider)(owner, id))
            .fold((f) => f, (_) => null);
      });
  Future<bool> select(String? id) => _run(() async {
        final owner = (await ref.read(sellerOwnerProvider.future))!;
        return (await ref.read(selectPhoneSellerUseCaseProvider)(owner, id))
            .fold((f) => f, (_) => null);
      });
  Future<bool> assign(String offerId, String? id) => _run(() async {
        final result =
            await ref.read(assignOfferSellerUseCaseProvider)(offerId, id);
        final failure = result.fold<Failure?>((f) => f, (_) => null);
        if (failure is SellerFailure &&
            failure.reason == SellerFailureReason.notAvailable) {
          final selected =
              await ref.read(selectedSellerUseCaseProvider).forNewOffer();
          final selection = selected.getOrElse(() => null);
          if (selection != null && selection.sellerId == id) {
            await ref.read(selectedSellerUseCaseProvider).discard(selection);
          }
        }
        return failure;
      });
}

String sellerError(Object? error) => error is Failure
    ? error.message
    : 'No pudimos completar la operación. Inténtalo de nuevo.';
