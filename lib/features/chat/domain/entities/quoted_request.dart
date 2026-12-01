import 'package:equatable/equatable.dart';

class QuotedRequest extends Equatable {
  const QuotedRequest({this.details, this.photoUrls = const []});
  final String? details;
  final List<String> photoUrls;

  @override
  List<Object?> get props => [details, photoUrls];
}
