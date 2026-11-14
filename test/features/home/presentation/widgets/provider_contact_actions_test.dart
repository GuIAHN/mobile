import 'package:flutter_test/flutter_test.dart';
import 'package:guiautomotriz_mobile/features/home/presentation/widgets/provider_detail_widgets.dart';
import 'package:guiautomotriz_mobile/features/vehicles/domain/entities/user_car.dart';

void main() {
  test('builds a WhatsApp inquiry with the selected vehicle', () {
    final message = ContactActions.providerInquiryMessage(
      vehicle: const UserCar(
        id: 'car-1',
        brand: 'Toyota',
        model: 'Corolla',
        year: 2020,
        version: 'XLE 1.8L',
      ),
    );
    final uri = ContactActions.whatsappUri(
      '0412-1234567',
      message: message,
    );

    expect(uri.host, 'wa.me');
    expect(uri.path, '/584121234567');
    expect(uri.queryParameters['text'], contains('Marca: Toyota'));
    expect(uri.queryParameters['text'], contains('Modelo: Corolla'));
    expect(uri.queryParameters['text'], contains('Año: 2020'));
    expect(uri.queryParameters['text'], contains('Versión: XLE 1.8L'));
    expect(uri.queryParameters['text'], contains('GuIA-HN'));
  });

  test('states when an older vehicle has no version data', () {
    final message = ContactActions.providerInquiryMessage(
      vehicle: const UserCar(
        id: 'legacy-car',
        brand: 'Honda',
        model: 'Civic',
        year: 2018,
      ),
    );

    expect(message, contains('Versión: No especificada'));
  });

  test('converts the API Venezuelan format to the WhatsApp country code', () {
    expect(ContactActions.whatsappUri('4121234567').path, '/584121234567');
    expect(ContactActions.whatsappUri('04121234567').path, '/584121234567');
    expect(ContactActions.whatsappUri('+1 4121234567').path, '/584121234567');
    expect(ContactActions.whatsappUri('+1 04121234567').path, '/584121234567');
    expect(ContactActions.whatsappUri('+58 4121234567').path, '/584121234567');
  });
}
