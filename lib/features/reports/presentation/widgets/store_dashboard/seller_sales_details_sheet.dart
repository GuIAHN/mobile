import 'package:flutter/material.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_decorations.dart';
import '../../../../../core/theme/app_icons.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../shared/widgets/app_text_field.dart';
import '../../../domain/entities/seller_sales.dart';
import 'seller_sales_presentation.dart';
import 'seller_sales_row.dart';

/// Read-only view of the selected period, with lazy rows and local filtering.
class SellerSalesDetailsSheet extends StatefulWidget {
  const SellerSalesDetailsSheet(
      {super.key, required this.sales, this.periodLabel});
  final SellerSales sales;
  final String? periodLabel;

  static Future<void> show(BuildContext context,
          {required SellerSales sales, String? periodLabel}) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (_) =>
            SellerSalesDetailsSheet(sales: sales, periodLabel: periodLabel),
      );

  @override
  State<SellerSalesDetailsSheet> createState() =>
      _SellerSalesDetailsSheetState();
}

class _SellerSalesDetailsSheetState extends State<SellerSalesDetailsSheet> {
  final _search = TextEditingController();
  void _filter() => setState(() {});

  @override
  void initState() {
    super.initState();
    _search.addListener(_filter);
  }

  @override
  void dispose() {
    _search.removeListener(_filter);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final rows = widget.sales.rows
        .where((row) =>
            SellerSalesPresentation.name(row).toLowerCase().contains(query))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: LayoutBuilder(
          builder: (context, constraints) => ConstrainedBox(
                constraints:
                    BoxConstraints(maxHeight: constraints.maxHeight * .9),
                child: Material(
                  color: AppColors.surface,
                  borderRadius: AppDecorations.sheet,
                  clipBehavior: Clip.antiAlias,
                  child: SafeArea(
                      top: false,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 8, 0),
                          child: Row(children: [
                            Expanded(
                                child: Text('Desglose de ventas',
                                    style: AppTypography.h2)),
                            IconButton(
                              tooltip: 'Cerrar desglose',
                              constraints: const BoxConstraints(
                                  minWidth: 48, minHeight: 48),
                              onPressed: () => Navigator.pop(context),
                              icon: const AppLineIcon(AppIcons.close),
                            ),
                          ]),
                        ),
                        Flexible(
                            fit: FlexFit.loose,
                            child: CustomScrollView(
                              key: const Key('seller-sales-list'),
                              shrinkWrap: true,
                              keyboardDismissBehavior:
                                  ScrollViewKeyboardDismissBehavior.onDrag,
                              slivers: [
                                SliverPadding(
                                  padding:
                                      const EdgeInsets.fromLTRB(24, 8, 24, 0),
                                  sliver: SliverToBoxAdapter(
                                      child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      if (!keyboardOpen) ...[
                                        if (widget.periodLabel != null) ...[
                                          Text('Últimos ${widget.periodLabel}',
                                              style: AppTypography.body),
                                          const SizedBox(height: AppSpacing.xs),
                                        ],
                                        Text('Entregadas · Sin envío · USD',
                                            style: AppTypography.bodySm),
                                        const SizedBox(height: AppSpacing.lg),
                                      ],
                                      AppTextField(
                                        label: 'BUSCAR NOMBRE',
                                        hint: 'Vendedor o Tienda',
                                        controller: _search,
                                        prefixIcon: AppIcons.search,
                                        textInputAction: TextInputAction.search,
                                        onFieldSubmitted: (_) =>
                                            FocusScope.of(context).unfocus(),
                                        suffixWidget: query.isEmpty
                                            ? null
                                            : IconButton(
                                                tooltip: 'Limpiar búsqueda',
                                                constraints:
                                                    const BoxConstraints(
                                                        minWidth: 48,
                                                        minHeight: 48),
                                                onPressed: _search.clear,
                                                icon: const AppLineIcon(
                                                    AppIcons.close,
                                                    size: AppIconSize.action),
                                              ),
                                      ),
                                    ],
                                  )),
                                ),
                                if (rows.isEmpty)
                                  SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(
                                        24, 0, 24, 24),
                                    sliver: SliverToBoxAdapter(
                                        child: Text(
                                      query.isEmpty
                                          ? 'No hay vendedores ni ventas para este período.'
                                          : 'No encontramos ese nombre.',
                                      style: AppTypography.body,
                                    )),
                                  )
                                else
                                  SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(
                                        24, 0, 24, 24),
                                    sliver: SliverList.builder(
                                      itemCount: rows.length,
                                      itemBuilder: (context, index) => Padding(
                                        key: ValueKey(rows[index].sellerId ??
                                            'store-unassigned'),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: AppSpacing.md),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              if (index > 0) ...[
                                                const Divider(height: 1),
                                                const SizedBox(
                                                    height: AppSpacing.lg),
                                              ],
                                              SellerSalesRowView(
                                                  row: rows[index]),
                                            ]),
                                      ),
                                    ),
                                  ),
                              ],
                            )),
                      ])),
                ),
              )),
    );
  }
}
