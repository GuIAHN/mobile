import 'package:flutter/material.dart';
import '../domain/enums/offer_status.dart';
import 'app_colors.dart';

extension OfferStatusVisuals on OfferStatus {
  IconData get icon {
    switch (this) {
      case OfferStatus.noOffers:
        return Icons.hourglass_empty_rounded;
      case OfferStatus.offersReceived:
        return Icons.local_offer_rounded;
      case OfferStatus.unquoted:
        return Icons.bolt_rounded;
      case OfferStatus.noQuoteYet:
        return Icons.chat_bubble_outline_rounded;
      case OfferStatus.sent:
      case OfferStatus.accepted:
        return Icons.send_rounded;
      case OfferStatus.discarded:
        return Icons.cancel_outlined;
      case OfferStatus.bought:
        return Icons.shopping_bag_rounded;
      case OfferStatus.delivered:
        return Icons.task_alt_rounded;
      case OfferStatus.cancelled:
        return Icons.block_rounded;
      case OfferStatus.unknown:
        return Icons.info_outline_rounded;
    }
  }

  Color get background {
    switch (this) {
      case OfferStatus.noOffers:
        return AppColors.warningLight;
      case OfferStatus.offersReceived:
        return AppColors.primaryMuted;
      case OfferStatus.unquoted:
        return AppColors.primaryMuted;
      case OfferStatus.noQuoteYet:
        return AppColors.grey100;
      case OfferStatus.sent:
      case OfferStatus.accepted:
        return AppColors.celesteMuted;
      case OfferStatus.bought:
      case OfferStatus.delivered:
        return AppColors.successLight;
      case OfferStatus.discarded:
        return AppColors.grey100;
      case OfferStatus.cancelled:
        return AppColors.errorLight;
      case OfferStatus.unknown:
        return AppColors.grey100;
    }
  }

  Color get foreground {
    switch (this) {
      case OfferStatus.noOffers:
        return AppColors.warningInk;
      case OfferStatus.offersReceived:
        return AppColors.primaryInk;
      case OfferStatus.unquoted:
        return AppColors.primaryInk;
      case OfferStatus.noQuoteYet:
        return AppColors.grey700;
      case OfferStatus.sent:
      case OfferStatus.accepted:
        return AppColors.celesteInk;
      case OfferStatus.bought:
      case OfferStatus.delivered:
        return AppColors.successInk;
      case OfferStatus.discarded:
        return AppColors.grey700;
      case OfferStatus.cancelled:
        return AppColors.errorInk;
      case OfferStatus.unknown:
        return AppColors.grey700;
    }
  }

  /// Color del borde/acento de jerarquía visual lateral de la card.
  Color get accentColor {
    switch (this) {
      case OfferStatus.bought:
      case OfferStatus.delivered:
        return AppColors.success;
      case OfferStatus.sent:
      case OfferStatus.accepted:
        return AppColors.celeste;
      case OfferStatus.unquoted:
        return AppColors.primary;
      case OfferStatus.noOffers:
        return AppColors.warning;
      case OfferStatus.offersReceived:
        return AppColors.celeste;
      case OfferStatus.noQuoteYet:
      case OfferStatus.discarded:
      case OfferStatus.unknown:
        return Colors.transparent;
      case OfferStatus.cancelled:
        return AppColors.error;
    }
  }
}
