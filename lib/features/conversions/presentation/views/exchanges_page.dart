import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/platform/platform_liquid_glass.dart';
import 'package:expense_tracker/core/router/app_router.dart';
import 'package:expense_tracker/core/sync/offline_sync_engine.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/app_glass_button.dart';
import 'package:expense_tracker/core/widgets/app_illustration.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_confirm_dialog.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/glass_shimmer.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/core/widgets/navigation/tab_scroll_coordinator.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/controllers/transaction_form_controller.dart';
import 'package:expense_tracker/features/conversions/presentation/views/convert_income_sheet.dart';
import 'package:expense_tracker/features/conversions/presentation/widgets/usd_income_exchange_card.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

enum _ExchangeFilter { all, available, completed }

/// Dedicated USD -> SYP Exchange page in the main navigation bar.
///
/// Built to be calm, clear, and effortless for older users:
/// - Top summary shows USD Ready to Exchange and Total SYP Received.
/// - Simple 3-way filter (All / Available / Completed) with live counts.
/// - Spacious cards for each USD income to record or delete exchanges.
/// - Fully exchanged incomes are clearly marked and blocked from further exchange.
class ExchangesPage extends StatefulWidget {
  const ExchangesPage({super.key});

  @override
  State<ExchangesPage> createState() => _ExchangesPageState();
}

class _ExchangesPageState extends State<ExchangesPage>
    with BranchScrollMixin<ExchangesPage> {
  @override
  int get branchIndex => 2;
  _ExchangeFilter _filter = _ExchangeFilter.all;

  Future<void> _confirmAndDeleteConversion(
    BuildContext context, {
    required String transactionId,
    required String conversionId,
  }) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await GlassConfirmDialog.show(
      context,
      title: l10n.deleteConversionTitle,
      message: l10n.deleteConversionMessage,
      confirmLabel: l10n.deleteBtn,
      icon: LucideIcons.trash2,
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final txCtrl = Get.find<TransactionsController>();
    final ok = await txCtrl.removeConversion(
      transactionId: transactionId,
      conversionId: conversionId,
    );
    if (ok && context.mounted) {
      showAppToast(context, l10n.toastConversionDeleted);
    }
  }

  void _goAddUsdIncome(BuildContext context) {
    final formCtrl = Get.find<TransactionFormController>();
    formCtrl
      ..prepareQuickAdd(TransactionType.income)
      ..setCurrency(CurrencyCode.usd);
    context.go(AppRoutes.add);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final txCtrl = Get.find<TransactionsController>();
    final settingsCtrl = Get.find<AppSettingsController>();

    return Obx(() {
      final lang = settingsCtrl.settings.value.locale.languageCode;
      final allUsdIncomes = txCtrl.allTransactions
          .where((tx) => tx.isUsdIncome)
          .toList()
        ..sort((a, b) => b.date.compareTo(a.date));

      final availableIncomes = allUsdIncomes
          .where((tx) => tx.remainingUSD > AppConstants.conversionTolerance)
          .toList();
      final completedIncomes = allUsdIncomes
          .where((tx) => tx.remainingUSD <= AppConstants.conversionTolerance)
          .toList();

      final visible = switch (_filter) {
        _ExchangeFilter.all => allUsdIncomes,
        _ExchangeFilter.available => availableIncomes,
        _ExchangeFilter.completed => completedIncomes,
      };

      final totalRemainingUsd = allUsdIncomes.fold<double>(
        0,
        (sum, tx) => sum + tx.remainingUSD,
      );
      final totalSypReceived = allUsdIncomes.fold<int>(
        0,
        (sum, tx) => sum + tx.convertedSYP,
      );
      final showShimmer = (txCtrl.isLoading.value ||
              (Get.isRegistered<OfflineSyncEngine>() &&
                  Get.find<OfflineSyncEngine>().isInitialCloudLoading.value)) &&
          allUsdIncomes.isEmpty;

      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: CustomScrollView(
            key: const ValueKey('exchanges_scroll_view'),
            controller: branchScrollController,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              // 1. Calm Top USD -> SYP Summary Card (scrolls up naturally away)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  allUsdIncomes.isNotEmpty ? 8 : 14,
                ),
                sliver: SliverToBoxAdapter(
                  child: GlassCard(
                    key: const ValueKey('exchanges_summary_card'),
                    borderRadius: 24,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: tokens.primarySoft,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                LucideIcons.arrowLeftRight,
                                size: 19,
                                color: tokens.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.usdConversionsTitle,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: tokens.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.exchangePageSubtitle,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (showShimmer)
                          const GlassShimmer(
                            child: Row(
                              children: [
                                Expanded(
                                  child: ShimmerBox(
                                    height: 76,
                                    borderRadius: 16,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: ShimmerBox(
                                    height: 76,
                                    borderRadius: 16,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: _SummaryStatTile(
                                  label: l10n.exchangeReadyUsdLabel,
                                  value: AppFormatters.formatUsd(
                                    totalRemainingUsd,
                                  ),
                                  accent: tokens.income,
                                  bg: tokens.incomeBg,
                                  border: tokens.incomeBorder,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _SummaryStatTile(
                                  label: l10n.exchangeTotalSypReceivedLabel,
                                  value: AppFormatters.formatSyp(
                                    totalSypReceived,
                                    languageCode: lang,
                                  ),
                                  accent: tokens.primary,
                                  bg: tokens.primarySoft,
                                  border:
                                      tokens.primary.withValues(alpha: 0.25),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),

              // 2. Sticky/Pinned Filter Switch (All | Available | Completed)
              if (allUsdIncomes.isNotEmpty)
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _PinnedExchangeFilterDelegate(
                    height: 56,
                    backdropColor: tokens.canvasBg,
                    child: Padding(
                      key: const ValueKey('exchanges_pinned_filter_bar'),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: GlassSegmentedControl<_ExchangeFilter>(
                        expand: true,
                        selected: _filter,
                        selectedColor: tokens.primary,
                        frostedGlassBackground: true,
                        onChanged: (next) => setState(() => _filter = next),
                        segments: [
                          GlassSegment(
                            value: _ExchangeFilter.all,
                            label:
                                '${l10n.exchangeFilterAll} (${allUsdIncomes.length})',
                          ),
                          GlassSegment(
                            value: _ExchangeFilter.available,
                            label:
                                '${l10n.exchangeFilterAvailable} (${availableIncomes.length})',
                          ),
                          GlassSegment(
                            value: _ExchangeFilter.completed,
                            label:
                                '${l10n.exchangeFilterCompleted} (${completedIncomes.length})',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // 3. USD Income Cards, Shimmer Skeleton, OR Clean Empty State
              if (showShimmer)
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 112),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      children: [
                        _ExchangeCardShimmer(),
                        SizedBox(height: 14),
                        _ExchangeCardShimmer(),
                      ],
                    ),
                  ),
                )
              else if (allUsdIncomes.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 112),
                  sliver: SliverToBoxAdapter(
                    child: GlassCard(
                      borderRadius: 24,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 30,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIllustration(
                            assetPath: AppAssets.emptyExchanges,
                            size: 132,
                            haloColor: tokens.income,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.noUsdIncomes,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: tokens.textMuted,
                            ),
                          ),
                          const SizedBox(height: 18),
                          AppGlassButton(
                            label: l10n.addUsdIncomeBtn,
                            icon: LucideIcons.circlePlus,
                            variant: AppGlassButtonVariant.prominent,
                            tint: tokens.income,
                            height: 48,
                            expand: false,
                            borderRadius: 14,
                            horizontalPadding: 20,
                            onPressed: () => _goAddUsdIncome(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else if (visible.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                  sliver: SliverToBoxAdapter(
                    child: GlassCard(
                      borderRadius: 22,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 28,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIllustration(
                            assetPath: AppAssets.emptyExchanges,
                            size: 112,
                            haloColor: tokens.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _filter == _ExchangeFilter.available
                                ? l10n.noAvailableExchanges
                                : l10n.noCompletedExchanges,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
                  sliver: SliverList.builder(
                    itemCount: visible.length,
                    itemBuilder: (context, index) {
                      final income = visible[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: UsdIncomeExchangeCard(
                          item: income,
                          languageCode: lang,
                          onExchangeTap: () => ConvertIncomeSheet.show(
                            context,
                            income: income,
                          ),
                          onDeleteConversionTap: (c) =>
                              _confirmAndDeleteConversion(
                            context,
                            transactionId: income.id,
                            conversionId: c.id,
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

class _PinnedExchangeFilterDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedExchangeFilterDelegate({
    required this.height,
    required this.backdropColor,
    required this.child,
  });

  final double height;
  final Color backdropColor;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final useBackdropScrim =
        overlapsContent && PlatformLiquidGlass.isIos(context);
    return Container(
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: useBackdropScrim
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.72, 1.0],
                colors: [
                  backdropColor.withValues(alpha: 0.78),
                  backdropColor.withValues(alpha: 0.36),
                  backdropColor.withValues(alpha: 0.0),
                ],
              )
            : null,
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedExchangeFilterDelegate oldDelegate) =>
      oldDelegate.height != height ||
      oldDelegate.backdropColor != backdropColor ||
      oldDelegate.child != child;
}

class _SummaryStatTile extends StatelessWidget {
  const _SummaryStatTile({
    required this.label,
    required this.value,
    required this.accent,
    required this.bg,
    required this.border,
  });

  final String label;
  final String value;
  final Color accent;
  final Color bg;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: LtrNumberText(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _ExchangeCardShimmer extends StatelessWidget {
  const _ExchangeCardShimmer();

  @override
  Widget build(BuildContext context) {
    return const GlassCard(
      borderRadius: 22,
      padding: EdgeInsets.all(18),
      child: GlassShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ShimmerBox(width: 46, height: 46, borderRadius: 13),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 120, height: 16, borderRadius: 7),
                      SizedBox(height: 6),
                      ShimmerBox(width: 88, height: 12, borderRadius: 6),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                ShimmerBox(width: 76, height: 40, borderRadius: 12),
              ],
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: ShimmerBox(height: 68, borderRadius: 14)),
                SizedBox(width: 10),
                Expanded(child: ShimmerBox(height: 68, borderRadius: 14)),
              ],
            ),
            SizedBox(height: 12),
            ShimmerBox(height: 9, borderRadius: 999),
            SizedBox(height: 14),
            ShimmerBox(height: 48, borderRadius: 14),
          ],
        ),
      ),
    );
  }
}
