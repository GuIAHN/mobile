import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/chat_conversation.dart';
import '../../../../shared/store_sellers/domain/offer_seller_selection.dart';
import '../repositories/chat_repository.dart';

class CreateQuoteUseCase {
  final ChatRepository repository;
  final OfferSellerSelection? sellerSelection;
  CreateQuoteUseCase(this.repository, {this.sellerSelection});

  Future<Either<Failure, ChatConversation>> call({
    required String threadId,
    String? searchMatchId,
    double? price,
    double? unitPrice,
    double? deliveryCost,
    String? brand,
    String? photoPath,
    List<String>? sparePhotoUrls,
    String? message,
  }) async {
    final selectionResult = await sellerSelection?.forNewOffer();
    final failure = selectionResult?.fold<Failure?>((f) => f, (_) => null);
    if (failure != null) return Left(failure);
    final selected = selectionResult?.getOrElse(() => null);
    final result = await repository.createQuote(
      sellerId: selected?.sellerId,
      threadId: threadId,
      searchMatchId: searchMatchId,
      price: price,
      unitPrice: unitPrice,
      deliveryCost: deliveryCost,
      brand: brand,
      photoPath: photoPath,
      sparePhotoUrls: sparePhotoUrls,
      message: message,
    );
    final error = result.fold<Failure?>((f) => f, (_) => null);
    if (selected != null &&
        error is SellerFailure &&
        error.reason == SellerFailureReason.notAvailable) {
      try {
        await sellerSelection!.discard(selected);
      } catch (_) {
        return const Left(UnexpectedFailure(
            message:
                'El vendedor ya no está disponible y no pudimos limpiar la selección de este teléfono. Revisa Perfil → Vendedores antes de reintentar.'));
      }
    }
    return result;
  }
}
