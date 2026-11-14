import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'profile_generation_provider.dart';
import 'profile_context_epoch_provider.dart';

/// Replaced together with the navigator on each completed profile transition.
/// The root still owns authentication, push, notifications and account storage.
class ProfileDataScope extends StatefulWidget {
  const ProfileDataScope(
      {super.key,
      required this.generation,
      required this.transportEpoch,
      required this.child});
  final int generation;
  final int transportEpoch;
  final Widget child;
  @override
  State<ProfileDataScope> createState() => _ProfileDataScopeState();
}

class _ProfileDataScopeState extends State<ProfileDataScope> {
  late final List<Override> _overrides;
  @override
  void initState() {
    super.initState();
    final epoch = widget.transportEpoch;
    final generation = widget.generation;
    _overrides = [
      profileContextEpochProvider.overrideWithValue(epoch),
      profileGenerationProvider.overrideWithValue(generation),
    ];
  }

  @override
  Widget build(BuildContext context) =>
      ProviderScope(overrides: _overrides, child: widget.child);
}
