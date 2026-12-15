import 'package:guiautomotriz_mobile/core/domain/enums/user_role.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/core/router/route_names.dart';
import 'package:guiautomotriz_mobile/core/notifications/notification_route_resolver.dart';

void main() {
  test('la invitación de Aliados abre Inicio en el perfil de taller', () {
    const type = 'guia_ally.invited';
    const data = {'profile': 'WORKSHOP'};
    expect(NotificationRouteResolver.resolve(type: type, data: data),
        RouteNames.allyInvitation);
    expect(NotificationRouteResolver.requiredProfile(type: type, data: data),
        UserRole.workshop);
  });

  for (final type in [
    'offer.delivery_marked',
    'offer.delivery_reminder',
    'sale_case.opened',
    'sale_case.escalated',
    'sale_case.resolved',
  ]) {
    test('$type opens the chat in the recipient profile', () {
      for (final (key, role) in [
        ('consumerId', UserRole.store),
        ('storeUserId', UserRole.workshop),
      ]) {
        final payload = {
          key: 'counterparty',
          'conversationId': 'sale-chat',
          'searchRequestId': 'request',
          'route': '/purchases/request',
        };
        expect(NotificationRouteResolver.resolve(type: type, data: payload),
            RouteNames.chatConversationPath('sale-chat'));
        expect(
            NotificationRouteResolver.requiredProfile(
                type: type, data: payload),
            role);
      }
    });
  }

  test(
      'request changes prefer the conversation and otherwise open the store request',
      () {
    expect(
        NotificationRouteResolver.resolve(
            type: 'offer.request_changed',
            data: const {
              'offerId': 'offer',
              'conversationId': 'chat',
              'searchRequestId': 'request'
            }),
        '/chats/chat');
    expect(
        NotificationRouteResolver.resolve(
            type: 'offer.request_changed',
            data: const {'offerId': 'offer', 'searchRequestId': 'request'}),
        '/sales/request');
    expect(
        NotificationRouteResolver.resolve(
            type: 'offer.request_changed', data: const {'offerId': 'offer'}),
        '/notifications');
  });
  for (final changed in [
    const ['price', 'photos'],
    '["price","photos"]',
    'price,photos'
  ]) {
    test('updated offers route with review context, changed=$changed', () {
      final route = Uri.parse(NotificationRouteResolver.resolve(
          type: 'offer.updated',
          data: {
            'offerId': 'offer',
            'searchRequestId': 'request',
            'changed': changed
          }));
      expect(route.path, '/purchases/request');
      expect(route.queryParameters,
          {'offerUpdated': 'offer', 'changed': 'price,photos'});
      final chat = Uri.parse(
          NotificationRouteResolver.resolve(type: 'offer.updated', data: {
        'offerId': 'offer',
        'searchRequestId': 'request',
        'conversationId': 'chat',
        'changed': changed
      }));
      expect(chat.path, '/chats/chat');
    });
  }

  group('NotificationRouteResolver', () {
    test('opens messages and inquiries in their conversation', () {
      expect(
        NotificationRouteResolver.resolve(
          type: 'message.new',
          data: const {'conversationId': 'conversation-1'},
        ),
        RouteNames.chatConversationPath('conversation-1'),
      );
      expect(
        NotificationRouteResolver.resolve(
          type: 'offer.inquiry',
          data: const {
            'conversationId': 'conversation-2',
            'searchRequestId': 'request-2',
          },
        ),
        RouteNames.chatConversationPath('conversation-2'),
      );
    });

    test('opens store requests and sold offers in sales', () {
      expect(
        NotificationRouteResolver.resolve(
          type: 'search.matched',
          data: const {'searchId': 'request-1'},
        ),
        RouteNames.saleDetailPath('request-1'),
      );
      expect(
        NotificationRouteResolver.resolve(
          type: 'offer.delivered',
          data: const {
            'searchRequestId': 'request-2',
            'consumerId': 'consumer-1',
            'conversationId': 'conversation-2',
          },
        ),
        RouteNames.saleDetailPath('request-2'),
      );
    });

    test('opens consumer offers and purchases in purchase detail', () {
      expect(
        NotificationRouteResolver.resolve(
          type: 'offer.new',
          data: const {'searchRequestId': 'request-1'},
        ),
        RouteNames.purchaseDetailPath('request-1'),
      );
      expect(
        NotificationRouteResolver.resolve(
          type: 'offer.bought',
          data: const {
            'searchRequestId': 'request-2',
            'storeUserId': 'store-user-1',
            'conversationId': 'conversation-2',
          },
        ),
        RouteNames.purchaseDetailPath('request-2'),
      );
    });

    test('supports legacy push payloads without tipo', () {
      expect(
        NotificationRouteResolver.resolve(
          type: '',
          data: const {'conversationId': 'conversation-1'},
        ),
        RouteNames.chatConversationPath('conversation-1'),
      );
      expect(
        NotificationRouteResolver.resolve(
          type: '',
          data: const {'searchId': 'request-1'},
        ),
        RouteNames.saleDetailPath('request-1'),
      );
    });

    test('accepts safe explicit routes and rejects external URLs', () {
      expect(
        NotificationRouteResolver.resolve(
          type: 'custom.kind',
          data: const {'route': '/chats/conversation-1'},
        ),
        '/chats/conversation-1',
      );
      expect(
        NotificationRouteResolver.resolve(
          type: 'custom.kind',
          data: const {'route': 'https://malicious.example'},
        ),
        RouteNames.notifications,
      );
    });
  });
}
