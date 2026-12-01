import '../../../../shared/profile_setup/profile_setup_scope.dart';
import '../../domain/entities/second_profile_draft.dart';
import '../providers/profiles_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/domain/enums/user_role.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/domain/entities/account_profiles.dart';
import '../../domain/entities/store_coverage_config.dart';
import '../providers/auth_provider.dart';

class SecondProfileSheet extends ConsumerStatefulWidget {
  const SecondProfileSheet(
      {super.key, required this.target, required this.userId});
  final UserRole target;
  final String userId;
  @override
  ConsumerState<SecondProfileSheet> createState() => _SecondProfileSheetState();
}

class _SecondProfileSheetState extends ConsumerState<SecondProfileSheet> {
  final _description = TextEditingController();
  final _address = TextEditingController();
  final _scroll = ScrollController();
  final _specialties = <String>{};
  ProfileCoverageSelection _coverage = const ProfileCoverageSelection();
  bool _delivery = false;
  ProfileCreationState get _creation =>
      ref.read(profileCreationProvider(widget.userId));
  bool get _saving => _creation.saving;
  AccountProfiles? get _created => _creation.created;
  String? get _error => _creation.errorMessage;
  bool get _workshop => widget.target.isWorkshop;
  SecondProfileDraft get _draft => SecondProfileDraft(
      target: widget.target,
      description: _description.text,
      specialtyIds: _specialties.toList(),
      address: _address.text,
      hasDelivery: _delivery,
      coverage: StoreCoverageConfig(
          servesAllBrands: _coverage.allBrands,
          brandIds: _coverage.allBrands ? [] : _coverage.brandIds.toList(),
          sparePartsTypes: _coverage.partTypes.toList(),
          subcategoryIds: _coverage.subcategoryIds.toList()));
  bool get _valid => _draft.validationFailure == null;
  @override
  void dispose() {
    _description.dispose();
    _address.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final created = await ref
        .read(profileCreationProvider(widget.userId).notifier)
        .submit(_draft);
    if (mounted && created && _scroll.hasClients) _scroll.jumpTo(0);
  }

  Widget _field(String label, TextEditingController controller,
          {required int maxLength, int lines = 1}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppTypography.overline),
        const SizedBox(height: 8),
        TextField(
            key: Key(_workshop
                ? 'second-profile-description'
                : 'second-profile-address'),
            controller: controller,
            maxLength: maxLength,
            minLines: lines,
            maxLines: lines + 2,
            style: AppTypography.body,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(counterText: '')),
      ]);

  @override
  Widget build(BuildContext context) {
    final label = _workshop ? 'taller' : 'tienda';
    final currentRole = ref.watch(authProvider).user?.role;
    ref.watch(profileCreationProvider(widget.userId));
    final setup = ProfileSetupScope.of(context);
    return LayoutBuilder(
        builder: (context, constraints) => ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .94),
            child: PopScope(
                canPop: !_saving,
                child: Material(
                  color: AppColors.background,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(28)),
                  clipBehavior: Clip.antiAlias,
                  child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: EdgeInsets.only(
                            bottom: MediaQuery.viewInsetsOf(context).bottom),
                        child: Column(
                            mainAxisSize: _created == null
                                ? MainAxisSize.max
                                : MainAxisSize.min,
                            children: [
                              Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(24, 8, 8, 0),
                                  child: Row(children: [
                                    Expanded(
                                        child: Text(
                                            _created == null
                                                ? 'Crear $label'
                                                : '${_workshop ? 'Taller' : 'Tienda'} creado',
                                            style: AppTypography.h1)),
                                    IconButton(
                                        key: const Key('close-second-profile'),
                                        tooltip: 'Cerrar',
                                        onPressed: _saving
                                            ? null
                                            : () =>
                                                Navigator.pop(context, false),
                                        constraints: const BoxConstraints(
                                            minWidth: 48, minHeight: 48),
                                        icon:
                                            const AppLineIcon(AppIcons.close)),
                                  ])),
                              Flexible(
                                  fit: _created == null
                                      ? FlexFit.tight
                                      : FlexFit.loose,
                                  child: SingleChildScrollView(
                                    controller: _scroll,
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (_created != null) ...[
                                            Text(
                                                'El perfil se añadió a tu misma cuenta. Sigues usando el perfil de ${currentRole?.isStore == true ? 'tienda' : 'taller'}.',
                                                style: AppTypography.body),
                                            if (_workshop &&
                                                _created?.workshopVerified !=
                                                    true)
                                              Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          top: 16),
                                                  child: Text(
                                                      'Tu taller está pendiente de verificación para aparecer en el directorio.',
                                                      style:
                                                          AppTypography.body)),
                                            const SizedBox(height: 24),
                                            _primary(
                                                'Seguir como ${currentRole?.isStore == true ? 'tienda' : 'taller'}',
                                                () => Navigator.pop(
                                                    context, false)),
                                            TextButton(
                                                style: _secondaryStyle,
                                                onPressed: () => Navigator.pop(
                                                    context, true),
                                                child:
                                                    Text('Cambiar a $label')),
                                          ] else ...[
                                            Text(
                                                'Compartirás nombre, foto, teléfono, ubicación y RIF. El correo y la contraseña siguen siendo los mismos. Crear el perfil no cambia el que estás usando.',
                                                style: AppTypography.bodySm),
                                            const SizedBox(height: 20),
                                            AbsorbPointer(
                                                absorbing: _saving,
                                                child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .stretch,
                                                    children: [
                                                      if (_workshop) ...[
                                                        _field(
                                                            'DESCRIPCIÓN DEL TALLER (OPCIONAL)',
                                                            _description,
                                                            maxLength:
                                                                SecondProfileDraft
                                                                    .maxDescriptionLength,
                                                            lines: 3),
                                                        const SizedBox(
                                                            height: 20),
                                                        Text(
                                                            'ESPECIALIDADES (OPCIONAL · MÁXIMO 50)',
                                                            style: AppTypography
                                                                .overline),
                                                        const SizedBox(
                                                            height: 12),
                                                        setup.specialtiesEditor(
                                                            _specialties,
                                                            (ids) =>
                                                                setState(() {
                                                                  _specialties
                                                                    ..clear()
                                                                    ..addAll(
                                                                        ids);
                                                                })),
                                                        Text(
                                                            'El taller necesita verificación antes de aparecer en el directorio.',
                                                            style: AppTypography
                                                                .bodySm),
                                                      ] else ...[
                                                        _field(
                                                            'DIRECCIÓN DE LA TIENDA',
                                                            _address,
                                                            maxLength:
                                                                SecondProfileDraft
                                                                    .maxAddressLength,
                                                            lines: 2),
                                                        SwitchListTile.adaptive(
                                                            contentPadding:
                                                                EdgeInsets.zero,
                                                            title: Text(
                                                                'Ofrecer delivery',
                                                                style:
                                                                    AppTypography
                                                                        .body),
                                                            value: _delivery,
                                                            onChanged: (value) =>
                                                                setState(() =>
                                                                    _delivery =
                                                                        value)),
                                                        Text(
                                                            'REPUESTOS QUE VENDES',
                                                            style: AppTypography
                                                                .overline),
                                                        const SizedBox(
                                                            height: 12),
                                                        setup.coverageEditor(
                                                            _coverage,
                                                            (value) => setState(
                                                                () =>
                                                                    _coverage =
                                                                        value)),
                                                      ],
                                                    ])),
                                            if (_error != null)
                                              Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          top: 16),
                                                  child: Semantics(
                                                      liveRegion: true,
                                                      child: Text(_error!,
                                                          key: const Key(
                                                              'second-profile-error'),
                                                          style: AppTypography
                                                              .bodySm
                                                              .copyWith(
                                                                  color: AppColors
                                                                      .errorInk)))),
                                            const SizedBox(height: 24),
                                            _primary(
                                                _saving
                                                    ? 'Creando perfil…'
                                                    : 'Crear $label',
                                                _valid && !_saving
                                                    ? _submit
                                                    : null),
                                          ],
                                        ]),
                                  )),
                            ]),
                      )),
                ))));
  }

  ButtonStyle get _secondaryStyle => TextButton.styleFrom(
      foregroundColor: AppColors.textPrimary,
      textStyle: AppTypography.title,
      minimumSize: const Size(48, 48));
  Widget _primary(String label, VoidCallback? action) => ElevatedButton(
      key: const Key('submit-second-profile'),
      onPressed: action,
      style: ElevatedButton.styleFrom(
          minimumSize: const Size(48, 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          textStyle: AppTypography.h1.copyWith(color: AppColors.textOnPrimary)),
      child: Text(label, textAlign: TextAlign.center));
}
