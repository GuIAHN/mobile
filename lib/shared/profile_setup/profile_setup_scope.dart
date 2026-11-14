import 'package:flutter/material.dart';

/// UI-only selection contract; no feature repositories, HTTP or domain models.
class ProfileCoverageSelection {
  const ProfileCoverageSelection(
      {this.subcategoryIds = const {},
      this.brandIds = const {},
      this.partTypes = const {},
      this.allBrands = false});
  final Set<String> subcategoryIds;
  final Set<String> brandIds;
  final Set<String> partTypes;
  final bool allBrands;
}

typedef SpecialtiesEditorBuilder = Widget Function(
    Set<String>, ValueChanged<Set<String>>);
typedef CoverageEditorBuilder = Widget Function(
    ProfileCoverageSelection, ValueChanged<ProfileCoverageSelection>);

class ProfileSetupScope extends InheritedWidget {
  const ProfileSetupScope(
      {super.key,
      required this.specialtiesEditor,
      required this.coverageEditor,
      required super.child});
  final SpecialtiesEditorBuilder specialtiesEditor;
  final CoverageEditorBuilder coverageEditor;
  static ProfileSetupScope of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<ProfileSetupScope>();
    assert(scope != null,
        'Install ProfileSetupIntegration at the navigation root.');
    return scope!;
  }

  @override
  bool updateShouldNotify(ProfileSetupScope oldWidget) =>
      oldWidget.specialtiesEditor != specialtiesEditor ||
      oldWidget.coverageEditor != coverageEditor;
}
