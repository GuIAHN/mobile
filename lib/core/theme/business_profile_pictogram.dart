import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'app_colors.dart';

enum BusinessProfilePicture { store, workshop }

/// Solid occupational pictograms requested specifically for profile selection.
/// Source SVGs retain Font Awesome Free attribution; other UI keeps Lucide.
class BusinessProfilePictogram extends StatelessWidget {
  const BusinessProfilePictogram({super.key, required this.picture});
  final BusinessProfilePicture picture;

  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: 32,
      child: ExcludeSemantics(
          child: SvgPicture.asset(
        picture == BusinessProfilePicture.store
            ? 'assets/images/profile_store.svg'
            : 'assets/images/profile_workshop.svg',
        width: 32,
        height: 32,
        colorFilter:
            const ColorFilter.mode(AppColors.textPrimary, BlendMode.srcIn),
      )));
}
