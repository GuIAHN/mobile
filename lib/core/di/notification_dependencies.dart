import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/chat/domain/usecases/get_conversation_profile_usecase.dart';
import '../../features/chat/presentation/providers/chat_providers.dart';

final getConversationProfileUseCaseProvider =
    Provider<GetConversationProfileUseCase>(
        (ref) =>
            GetConversationProfileUseCase(ref.watch(chatRepositoryProvider)),
        dependencies: [chatRepositoryProvider]);
