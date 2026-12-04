import '../../features/chat/domain/usecases/manage_request_sharing_usecase.dart';
import 'store_sellers_dependencies.dart';
import '../../features/chat/domain/usecases/start_chat_from_offer_usecase.dart';
import '../../features/chat/domain/usecases/get_conversation_details_usecase.dart';
import '../../features/chat/domain/usecases/get_my_conversations_usecase.dart';
import '../../features/chat/domain/usecases/get_latest_conversation_message_usecase.dart';
import '../session/profile_generation_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/chat/data/datasources/chat_remote_datasource.dart';
import '../../features/chat/data/repositories/chat_repository_impl.dart';
import '../../features/chat/domain/repositories/chat_repository.dart';
import '../../features/chat/domain/usecases/get_chat_threads_usecase.dart';
import '../../features/chat/domain/usecases/get_request_detail_usecase.dart';
import '../../features/chat/domain/usecases/get_conversations_usecase.dart';
import '../../features/chat/domain/usecases/get_messages_usecase.dart';
import '../../features/chat/domain/usecases/create_quote_usecase.dart';
import '../../features/chat/domain/usecases/quote_offer_usecase.dart';
import '../../features/chat/domain/usecases/buy_offer_usecase.dart';
import '../../features/chat/domain/usecases/deliver_offer_usecase.dart';
import '../../features/chat/domain/usecases/confirm_delivery_usecase.dart';
import '../../features/chat/domain/usecases/object_delivery_usecase.dart';
import '../../features/chat/domain/usecases/respond_cancellation_request_usecase.dart';
import '../../features/chat/domain/usecases/withdraw_cancellation_request_usecase.dart';
import '../../features/chat/domain/usecases/mark_as_read_usecase.dart';
import '../../features/chat/domain/usecases/cancel_offer_usecase.dart';
import '../../features/chat/domain/usecases/cancel_sale_by_store_usecase.dart';
import '../../features/chat/domain/usecases/decline_match_usecase.dart';
import '../../features/chat/domain/usecases/undo_decline_usecase.dart';
import '../providers/current_user_provider.dart';
import '../session/session_generation_provider.dart';
import '../network/profile_dio_client_provider.dart';

final chatRemoteDataSourceProvider = Provider<ChatRemoteDataSource>((ref) {
  final dioClient = ref.watch(profileDioClientProvider);
  return ChatRemoteDataSource(
    dioClient,
    () => ref.read(currentUserProvider)?.id ?? '',
  );
}, dependencies: [
  profileGenerationProvider,
  currentUserProvider,
  profileDioClientProvider,
  sessionGenerationProvider
]);

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final dataSource = ref.watch(chatRemoteDataSourceProvider);
  return ChatRepositoryImpl(
    remoteDataSource: dataSource,
    getCurrentRole: () => ref.read(currentRoleProvider),
  );
}, dependencies: [
  profileGenerationProvider,
  chatRemoteDataSourceProvider,
  currentRoleProvider,
  sessionGenerationProvider
]);

final getChatThreadsUseCaseProvider = Provider<GetChatThreadsUseCase>((ref) {
  return GetChatThreadsUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final manageRequestSharingUseCaseProvider =
    Provider<ManageRequestSharingUseCase>(
  (ref) => ManageRequestSharingUseCase(ref.watch(chatRepositoryProvider)),
  dependencies: [
    profileGenerationProvider,
    chatRepositoryProvider,
    sessionGenerationProvider
  ],
);

final getRequestDetailUseCaseProvider = Provider<GetRequestDetailUseCase>(
    (ref) {
  return GetRequestDetailUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final getConversationsUseCaseProvider = Provider<GetConversationsUseCase>(
    (ref) {
  return GetConversationsUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final getMessagesUseCaseProvider = Provider<GetMessagesUseCase>((ref) {
  return GetMessagesUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final createQuoteUseCaseProvider = Provider<CreateQuoteUseCase>((ref) {
  return CreateQuoteUseCase(ref.watch(chatRepositoryProvider),
      sellerSelection: ref.watch(selectedSellerUseCaseProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  selectedSellerUseCaseProvider,
  sessionGenerationProvider
]);

final quoteOfferUseCaseProvider = Provider<QuoteOfferUseCase>((ref) {
  return QuoteOfferUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final buyOfferUseCaseProvider = Provider<BuyOfferUseCase>((ref) {
  return BuyOfferUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final deliverOfferUseCaseProvider = Provider<DeliverOfferUseCase>((ref) {
  return DeliverOfferUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final confirmDeliveryUseCaseProvider = Provider<ConfirmDeliveryUseCase>((ref) {
  return ConfirmDeliveryUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final objectDeliveryUseCaseProvider = Provider<ObjectDeliveryUseCase>((ref) {
  return ObjectDeliveryUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final respondCancellationRequestUseCaseProvider =
    Provider<RespondCancellationRequestUseCase>((ref) {
  return RespondCancellationRequestUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final withdrawCancellationRequestUseCaseProvider =
    Provider<WithdrawCancellationRequestUseCase>((ref) {
  return WithdrawCancellationRequestUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final markAsReadUseCaseProvider = Provider<MarkAsReadUseCase>((ref) {
  return MarkAsReadUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final cancelOfferUseCaseProvider = Provider<CancelOfferUseCase>((ref) {
  return CancelOfferUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final cancelSaleByStoreUseCaseProvider = Provider<CancelSaleByStoreUseCase>(
    (ref) {
  return CancelSaleByStoreUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final declineMatchUseCaseProvider = Provider<DeclineMatchUseCase>((ref) {
  return DeclineMatchUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final undoDeclineUseCaseProvider = Provider<UndoDeclineUseCase>((ref) {
  return UndoDeclineUseCase(ref.watch(chatRepositoryProvider));
}, dependencies: [
  profileGenerationProvider,
  chatRepositoryProvider,
  sessionGenerationProvider
]);

final getLatestConversationMessageUseCaseProvider = Provider<
        GetLatestConversationMessageUseCase>(
    (ref) =>
        GetLatestConversationMessageUseCase(ref.watch(chatRepositoryProvider)),
    dependencies: [
      profileGenerationProvider,
      chatRepositoryProvider,
      sessionGenerationProvider
    ]);

final getMyConversationsUseCaseProvider = Provider<GetMyConversationsUseCase>(
    (ref) => GetMyConversationsUseCase(ref.watch(chatRepositoryProvider)),
    dependencies: [
      profileGenerationProvider,
      chatRepositoryProvider,
      sessionGenerationProvider
    ]);

final getConversationDetailsUseCaseProvider =
    Provider<GetConversationDetailsUseCase>(
        (ref) =>
            GetConversationDetailsUseCase(ref.watch(chatRepositoryProvider)),
        dependencies: [
      profileGenerationProvider,
      chatRepositoryProvider,
      sessionGenerationProvider
    ]);

final startChatFromOfferUseCaseProvider = Provider<StartChatFromOfferUseCase>(
    (ref) => StartChatFromOfferUseCase(ref.watch(chatRepositoryProvider)),
    dependencies: [
      profileGenerationProvider,
      chatRepositoryProvider,
      sessionGenerationProvider
    ]);
