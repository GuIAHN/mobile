import '../../../../core/utils/quote_amounts.dart';
import '../../../../core/utils/formatters.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../shared/photos/presentation/photo_upload_providers.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/photos/request_photos_controller.dart';
import '../../../../shared/photos/request_photos_editor.dart';
import '../../domain/entities/chat_conversation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';

/// Formatea el texto con separadores de miles mientras se escribe
/// (`12500` → `12,500`), limitando a 8 dígitos.
/// Permite ingresar montos numéricos con decimales (máximo 8 enteros, 2 decimales),
/// permitiendo el uso de punto o coma como separador decimal.
class _DecimalFormatter extends TextInputFormatter {
  static const maxIntegerDigits = 8;
  static const maxDecimalDigits = 2;

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    // Normaliza coma a punto
    String text = newValue.text.replaceAll(',', '.');

    // Valida que solo tenga dígitos y como máximo un punto decimal
    final regExp = RegExp(r'^[0-9]*\.?[0-9]*$');
    if (!regExp.hasMatch(text)) {
      return oldValue;
    }

    // Separa la parte entera y decimal
    final parts = text.split('.');
    if (parts[0].length > maxIntegerDigits) {
      return oldValue;
    }

    if (parts.length > 1 && parts[1].length > maxDecimalDigits) {
      return oldValue;
    }

    int selectionIndex = newValue.selection.end;
    if (selectionIndex > text.length) {
      selectionIndex = text.length;
    }

    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: selectionIndex),
    );
  }
}

/// Hoja de cotización con entrada de monto limpia: número grande en naranja
/// con símbolo `$`, sin fondo ni teclado propio (usa el teclado del sistema).
///
/// Devuelve solo los campos modificados. La carga y el guardado conservan el borrador.
class QuoteInputDialog extends StatefulWidget {
  final String requestTitle;
  final int quantity;
  final ScrollController scrollController;
  final ChatConversation? initialOffer;
  final RequestPhotosController? photosController;
  final Future<Failure?> Function(Map<String, dynamic>)? onSubmit;
  final ValueChanged<bool>? onSavingChanged;

  const QuoteInputDialog({
    super.key,
    required this.requestTitle,
    this.quantity = 1,
    required this.scrollController,
    this.initialOffer,
    this.photosController,
    this.onSubmit,
    this.onSavingChanged,
  });

  static Future<Map<String, dynamic>?> show(
    BuildContext context,
    String title, {
    int quantity = 1,
    ChatConversation? initialOffer,
    RequestPhotosController? photosController,
    Future<Failure?> Function(Map<String, dynamic>)? onSubmit,
  }) async {
    final busy = ValueNotifier(false);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    try {
      return await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        isDismissible: onSubmit == null,
        enableDrag: onSubmit == null,
        showDragHandle: false,
        backgroundColor: Colors.transparent,
        barrierColor: Colors.black.withValues(alpha: 0.5),
        sheetAnimationStyle: AnimationStyle(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
          reverseDuration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
        ),
        builder: (context) => ValueListenableBuilder<bool>(
            valueListenable: busy,
            builder: (context, saving, _) => DraggableScrollableSheet(
                  expand: false,
                  minChildSize: 0.28,
                  initialChildSize: 0.92,
                  maxChildSize: 0.96,
                  shouldCloseOnMinExtent: !saving,
                  builder: (context, scrollController) => QuoteInputDialog(
                    requestTitle: title,
                    quantity: quantity,
                    scrollController: scrollController,
                    initialOffer: initialOffer,
                    photosController: photosController,
                    onSubmit: onSubmit,
                    onSavingChanged: (value) => busy.value = value,
                  ),
                )),
      );
    } finally {
      busy.dispose();
    }
  }

  @override
  State<QuoteInputDialog> createState() => _QuoteInputDialogState();
}

class _QuoteInputDialogState extends State<QuoteInputDialog> {
  final _priceController = TextEditingController();
  final _brandController = TextEditingController();
  final _deliveryController = TextEditingController();

  final _priceFocus = FocusNode();

  final _messageController = TextEditingController();
  late final RequestPhotosController _photos;
  final _errorKey = GlobalKey();
  bool _saving = false;
  bool _locked = false;
  String? _errorMessage;
  bool get _editing => widget.initialOffer?.hasFormalQuote == true;
  double? get _initialUnitPrice =>
      widget.initialOffer?.unitPrice ??
      (widget.initialOffer?.price == null
          ? null
          : widget.initialOffer!.price! / widget.quantity);
  String _amount(double? value) => value?.toStringAsFixed(2) ?? '';
  void _changed() {
    if (mounted) setState(() => _errorMessage = null);
  }

  @override
  void initState() {
    super.initState();
    _priceController.text = _amount(_initialUnitPrice);
    _deliveryController.text = _amount(widget.initialOffer?.deliveryCost);
    _brandController.text = widget.initialOffer?.spareBrand ?? '';
    _messageController.text = widget.initialOffer?.offerMessage ?? '';
    _photos = widget.photosController ??
        RequestPhotosController(
            (path) => ProviderScope.containerOf(context)
                .read(offerPhotoUploadProvider)(path),
            initialUrls: widget.initialOffer?.offerPhotos ?? const [],
            keepRemovedPhotos: true);
    for (final controller in [
      _priceController,
      _brandController,
      _deliveryController,
      _messageController
    ]) {
      controller.addListener(_changed);
    }
    _photos.addListener(_changed);
  }

  @override
  void dispose() {
    _priceController.dispose();
    _brandController.dispose();
    _deliveryController.dispose();
    _priceFocus.dispose();
    _messageController.dispose();
    _photos.removeListener(_changed);
    if (widget.photosController == null) _photos.dispose();
    super.dispose();
  }

  double? _value(TextEditingController c) {
    final text = c.text.replaceAll(',', '.').trim();
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  Map<String, dynamic> get _changes {
    final initial = widget.initialOffer;
    final delivery = _value(_deliveryController);
    final brand = _brandController.text.trim();
    final message = _messageController.text.trim();
    return {
      if (!_editing ||
          _value(_priceController) !=
              double.tryParse(_amount(_initialUnitPrice)))
        'unitPrice': _value(_priceController),
      'updateDeliveryCost': !_editing || delivery != initial?.deliveryCost,
      if (!_editing || delivery != initial?.deliveryCost)
        'deliveryCost': delivery,
      if (brand != (initial?.spareBrand ?? '').trim()) 'brand': brand,
      if (message != (initial?.offerMessage ?? '').trim()) 'message': message,
      if (_photos.ready &&
          !listEquals(_photos.urls, initial?.offerPhotos ?? const <String>[]))
        'sparePhotoUrls': _photos.urls,
    };
  }

  // Confirming an unchanged amount is an explicit submit action, separate
  // from saving photos/brand/note. Only price-bearing patches renew the quote.
  bool get _confirmUnchangedPrice =>
      _editing &&
      widget.initialOffer?.requestChangedSinceQuote == true &&
      !_changes.keys.any((key) => key != 'updateDeliveryCost') &&
      _changes['updateDeliveryCost'] != true;

  Map<String, dynamic> get _patch => {
        ..._changes,
        if (_confirmUnchangedPrice) 'unitPrice': _value(_priceController),
      };

  bool get _canSubmit {
    final cents = QuoteAmounts.cents(_priceController.text);
    final note = _messageController.text.trim();
    final validNote = note.length <= 280 &&
        (note.isNotEmpty ||
            (widget.initialOffer?.offerMessage ?? '').trim().isEmpty);
    final delivery = _value(_deliveryController);
    final hasChanges = !_editing ||
        _patch.keys.any((key) => key != 'updateDeliveryCost') ||
        _patch['updateDeliveryCost'] == true;
    return !_saving &&
        !_locked &&
        _photos.ready &&
        validNote &&
        hasChanges &&
        cents != null &&
        cents > 0 &&
        cents * widget.quantity <= QuoteAmounts.maxSubtotalCents &&
        (_deliveryController.text.trim().isEmpty ||
            (delivery != null &&
                delivery.isFinite &&
                delivery >= 0 &&
                delivery <= 99999999.99));
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    FocusScope.of(context).unfocus();
    final patch = _patch;
    if (widget.onSubmit == null) {
      Navigator.pop(context, patch);
      return;
    }
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    widget.onSavingChanged?.call(true);
    Failure? failure;
    try {
      failure = await widget.onSubmit!(patch);
    } catch (_) {
      failure = const UnexpectedFailure();
    }
    if (!mounted) return;
    if (failure == null) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        HapticFeedback.mediumImpact();
      }
      Navigator.pop(context, patch);
      return;
    }
    setState(() {
      _saving = false;
      _locked = failure!.code == 409;
      _errorMessage = failure.message;
    });
    widget.onSavingChanged?.call(false);
    if (failure is RequestPhotosUnavailableFailure) _photos.requireReupload();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _errorKey.currentContext != null) {
        Scrollable.ensureVisible(_errorKey.currentContext!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
        canPop: !_saving,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              controller: widget.scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
              child: AbsorbPointer(
                  absorbing: _saving,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Semantics(
                          label:
                              'Arrastra hacia abajo para cerrar la cotización',
                          child: Container(
                            key: const Key('quote-sheet-drag-handle'),
                            width: 40,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: AppColors.grey300,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),

                      // Encabezado
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 48),
                            child: Text(
                              _editing ? 'Editar oferta' : 'Enviar oferta',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.hankenGrotesk(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: IconButton(
                              key: const Key('close-quote-sheet'),
                              tooltip: 'Cerrar cotización',
                              onPressed:
                                  _saving ? null : () => Navigator.pop(context),
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              icon: const AppLineIcon(
                                AppIcons.close,
                                size: AppIconSize.action,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.requestTitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.hankenGrotesk(
                          fontSize: 13.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 26),

                      Text('PRECIO POR UNIDAD',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hankenGrotesk(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 8),
                      // Monto: número grande naranja con $
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: _AmountField(
                          controller: _priceController,
                          focusNode: _priceFocus,
                          autofocus: !_editing,
                          fontSize: 72,
                        ),
                      ),

                      const SizedBox(height: 16),
                      Text(
                          '${widget.quantity} ${widget.quantity == 1 ? 'unidad' : 'unidades'} · Subtotal ${Formatters.currency(QuoteAmounts.subtotal(_priceController.text, widget.quantity))}',
                          key: const Key('quote-quantity-subtotal'),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hankenGrotesk(
                              fontSize: 16,
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 24),

                      if (widget.initialOffer == null ||
                          widget.initialOffer!.hasDelivery)
                        _DeliverySection(controller: _deliveryController)
                      else
                        Text('Retiro en tienda',
                            textAlign: TextAlign.center,
                            style: AppTypography.body),
                      const SizedBox(height: 12),
                      Text(
                          'Total ${Formatters.currency(QuoteAmounts.total(QuoteAmounts.subtotal(_priceController.text, widget.quantity), _value(_deliveryController))!)}',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.hankenGrotesk(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      const SizedBox(height: 20),

                      const _ThinDivider(),
                      const SizedBox(height: 20),

                      // Detalles opcionales
                      _OptionalDetails(
                        brandController: _brandController,
                        messageController: _messageController,
                        requireMessage:
                            (widget.initialOffer?.offerMessage ?? '')
                                .trim()
                                .isNotEmpty,
                      ),
                      const SizedBox(height: 24),
                      RequestPhotosEditor(controller: _photos),
                      if (_errorMessage != null)
                        Padding(
                            key: _errorKey,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Semantics(
                                liveRegion: true,
                                child: Text(_errorMessage!,
                                    style: AppTypography.bodySm
                                        .copyWith(color: AppColors.errorInk)))),
                      const SizedBox(height: 24),
                      _SubmitButton(
                          enabled: _canSubmit,
                          onPressed: _submit,
                          label: _confirmUnchangedPrice
                              ? 'CONFIRMAR PRECIO'
                              : _editing
                                  ? 'GUARDAR CAMBIOS'
                                  : 'ENVIAR OFERTA',
                          isSaving: _saving),
                    ],
                  )),
            ),
          ),
        ));
  }
}

// ── Campo de monto: $ + número grande naranja, sin fondo ────────────────────

class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final double fontSize;

  const _AmountField({
    required this.controller,
    required this.focusNode,
    this.autofocus = false,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final measure = TextPainter(
        text: TextSpan(
            text: '\$ ${controller.text.isEmpty ? '00.00' : controller.text}',
            style: GoogleFonts.hankenGrotesk(
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                letterSpacing: -2)),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final fittedSize = fontSize *
          (constraints.maxWidth / (measure.width + 12)).clamp(0.2, 1.0);
      measure.dispose();
      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              r'$',
              style: GoogleFonts.hankenGrotesk(
                fontSize: (fittedSize * 0.40).clamp(16.0, fontSize),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Semantics(
                textField: true,
                label: 'Precio por unidad en dólares',
                child: IntrinsicWidth(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: autofocus,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.left,
                    cursorColor: AppColors.primary,
                    inputFormatters: [_DecimalFormatter()],
                    style: GoogleFonts.hankenGrotesk(
                      fontSize: fittedSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -2,
                      height: 1.0,
                      color: AppColors.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      hintText: '00.00',
                      hintStyle: GoogleFonts.hankenGrotesk(
                        fontSize: fittedSize,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -2,
                        height: 1.0,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}

// ── Detalles opcionales (marca + foto) ──────────────────────────────────────

class _ThinDivider extends StatelessWidget {
  const _ThinDivider();

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: AppColors.border);
  }
}

class _DeliverySection extends StatelessWidget {
  const _DeliverySection({
    required this.controller,
  });

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'PRECIO DEL DELIVERY (OPCIONAL)',
          style: GoogleFonts.hankenGrotesk(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          textField: true,
          label: 'Precio del delivery, opcional',
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [_DecimalFormatter()],
            style: GoogleFonts.hankenGrotesk(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              hintText: '0.00',
              helperText:
                  'Déjalo vacío si no ofrecerás delivery. Escribe 0 si es gratis.',
              helperMaxLines: 5,
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 16, right: 12),
                child: AppLineIcon(
                  AppIcons.delivery,
                  size: AppIconSize.action,
                  color: AppColors.textSecondary,
                ),
              ),
              prefixIconConstraints: const BoxConstraints(minWidth: 48),
              prefixText: r'$ ',
              filled: true,
              fillColor: AppColors.surface,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: AppColors.borderFocus, width: 1.5),
              ),
              hintStyle: GoogleFonts.hankenGrotesk(
                color: AppColors.textPlaceholder,
                fontWeight: FontWeight.w400,
              ),
              helperStyle: GoogleFonts.hankenGrotesk(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OptionalDetails extends StatelessWidget {
  const _OptionalDetails(
      {required this.brandController,
      required this.messageController,
      this.requireMessage = false});
  final TextEditingController brandController;
  final TextEditingController messageController;
  final bool requireMessage;
  InputDecoration _decoration(String hint) => InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border)));
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('MARCA DEL REPUESTO (OPCIONAL)', style: AppTypography.overline),
        const SizedBox(height: 8),
        TextField(
            key: const Key('quote-brand'),
            controller: brandController,
            textCapitalization: TextCapitalization.words,
            style: AppTypography.body,
            decoration: _decoration('Ej. Bosch, Toyota, etc.')),
        const SizedBox(height: 18),
        Text(
            requireMessage
                ? 'NOTA PARA EL CLIENTE'
                : 'NOTA PARA EL CLIENTE (OPCIONAL)',
            style: AppTypography.overline),
        const SizedBox(height: 8),
        TextField(
            key: const Key('quote-message'),
            controller: messageController,
            minLines: 2,
            maxLines: 4,
            maxLength: 280,
            style: AppTypography.body,
            decoration: _decoration('Detalles sobre el repuesto o la entrega')
                .copyWith(
                    errorText:
                        requireMessage && messageController.text.trim().isEmpty
                            ? 'La nota existente no puede quedar vacía.'
                            : null)),
      ]);
}

// ── Botón de envío ───────────────────────────────────────────────────────────

class _SubmitButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback onPressed;
  final String label;
  final bool isSaving;

  const _SubmitButton(
      {required this.enabled,
      required this.onPressed,
      this.label = 'ENVIAR OFERTA',
      this.isSaving = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.4),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.textOnPrimary,
          disabledBackgroundColor:
              isSaving ? AppColors.primary : const Color(0xFFD9DCE1),
          disabledForegroundColor: const Color(0xFF9AA0A8),
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
        ),
        child: isSaving
            ? SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                    value: MediaQuery.disableAnimationsOf(context) ? 0.5 : null,
                    strokeWidth: 2,
                    color: AppColors.textOnPrimary,
                    semanticsLabel: 'Guardando oferta'))
            : Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: GoogleFonts.hankenGrotesk(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
      ),
    );
  }
}
