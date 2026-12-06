import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_confirm_dialog.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/views/edit_transaction_sheet.dart';
import 'package:expense_tracker/features/conversions/presentation/views/convert_income_sheet.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Spacious Transaction Detail & Actions bottom sheet opened when tapping any
/// transaction row in History or Recent Entries.
class TransactionDetailSheet extends StatelessWidget {
  const TransactionDetailSheet({required this.initialTransaction, super.key});

  final TransactionEntity initialTransaction;

  static Future<void> show(
    BuildContext context, {
    required TransactionEntity transaction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionDetailSheet(initialTransaction: transaction),
    );
  }

  Future<bool> _confirmDeleteDialog(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    final l10n = AppLocalizations.of(context);
    return GlassConfirmDialog.show(
      context,
      title: title,
      message: message,
      confirmLabel: l10n.deleteBtn,
      icon: LucideIcons.trash2,
      isDestructive: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final txCtrl = Get.find<TransactionsController>();
    final settingsCtrl = Get.find<AppSettingsController>();

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 500,
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
        child: GlassCard(
          enableBlur: true,
          blurSigma: 14,
          borderRadius: GlassThemeTokens.modalRadius,
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Obx(() {
            final item =
                txCtrl.findById(initialTransaction.id) ?? initialTransaction;
            final settings = settingsCtrl.settings.value;
            final lang = settings.locale.languageCode;
            final dailyRate = settings.dailyRate;
            final accent = item.isIncome ? tokens.income : tokens.expense;
            final sign = item.isIncome ? '+' : '−';

            final primaryAmt = item.currency == CurrencyCode.syp
                ? '$sign${AppFormatters.formatSyp(item.amount, languageCode: lang)}'
                : '$sign${AppFormatters.formatUsd(item.amount)}';
            final secondaryAmt = item.currency == CurrencyCode.syp
                ? '≈ ${AppFormatters.formatUsd(item.valueInUsd(dailyRate))}'
                : '≈ ${AppFormatters.formatSyp(item.valueInSyp(dailyRate), languageCode: lang)}';

            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: tokens.hintColor.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.transactionDetailsTitle,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(LucideIcons.x, color: tokens.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Hero Summary Header
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: item.isIncome ? tokens.incomeBg : tokens.expenseBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: item.isIncome
                            ? tokens.incomeBorder
                            : tokens.expenseBorder,
                      ),
                    ),
                    child: Column(
                      children: [
                        CategoryIconBadge(
                          category: item.category,
                          size: 48,
                          iconSize: 22,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          CategoryStyles.displayTitle(item, l10n),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        LtrNumberText(
                          primaryAmt,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 2),
                        LtrNumberText(
                          secondaryAmt,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Structured Metadata Rows
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.glassSoft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: tokens.glassBorderSubtle),
                    ),
                    child: Column(
                      children: [
                        if (item.isIncome) ...[
                          _DetailRow(
                            icon: LucideIcons.tag,
                            label: l10n.categoryLabel,
                            value: CategoryStyles.localizedLabel(
                              item.incomeCategory,
                              l10n,
                            ),
                          ),
                          Divider(height: 1, color: tokens.glassBorderSubtle),
                        ],
                        _DetailRow(
                          icon: LucideIcons.calendar,
                          label: l10n.dateLabel,
                          value: AppFormatters.formatUtcDate(
                            item.date,
                            languageCode: lang,
                          ),
                        ),
                        Divider(height: 1, color: tokens.glassBorderSubtle),
                        _DetailRow(
                          icon: LucideIcons.coins,
                          label: l10n.currencyLabel,
                          value: item.currency.value,
                        ),
                        Divider(height: 1, color: tokens.glassBorderSubtle),
                        _DetailRow(
                          icon: LucideIcons.arrowLeftRight,
                          label: l10n.exchangeRateLabel,
                          valueWidget: LtrNumberText(
                            l10n.rateTag(
                              AppFormatters.formatRate(dailyRate),
                            ),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                        Divider(height: 1, color: tokens.glassBorderSubtle),
                        _DetailRow(
                          icon: LucideIcons.fileText,
                          label: l10n.notesLabel,
                          value: item.notes.isNotEmpty
                              ? item.notes
                              : l10n.noNotesLabel,
                          mutedValue: item.notes.isEmpty,
                        ),
                      ],
                    ),
                  ),

                  // USD Income Exchanges Section
                  if (item.isUsdIncome) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: tokens.glassSoft,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: tokens.glassBorderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                LucideIcons.arrowLeftRight,
                                size: 15,
                                color: tokens.primary,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  l10n.convertHistoryLabel,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                              LtrNumberText(
                                '${item.conversionPercentage}%',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: tokens.income,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (item.conversionPercentage / 100)
                                  .clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: tokens.glassBorderSubtle,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(tokens.income),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.remainingUsdLabel(
                              AppFormatters.formatUsd(item.remainingUSD),
                            ),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.income,
                            ),
                          ),
                          if (item.conversions.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            ...item.conversions.map((c) {
                              return Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.primarySoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: LtrNumberText(
                                        '${AppFormatters.formatUsd(c.usdAmount)} @ '
                                        '${AppFormatters.formatRate(c.exchangeRate)} → '
                                        '${AppFormatters.formatSyp(c.sypAmount, languageCode: lang)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.primary,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () async {
                                        final confirmed =
                                            await _confirmDeleteDialog(
                                          context,
                                          title: l10n.deleteConversionTitle,
                                          message: l10n.deleteConversionMessage,
                                        );
                                        if (!confirmed) return;
                                        final ok =
                                            await txCtrl.removeConversion(
                                          transactionId: item.id,
                                          conversionId: c.id,
                                        );
                                        if (ok && context.mounted) {
                                          showAppToast(
                                            context,
                                            l10n.toastConversionDeleted,
                                          );
                                        }
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          LucideIcons.x,
                                          size: 14,
                                          color: tokens.danger,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: () => ConvertIncomeSheet.show(
                                context,
                                income: item,
                              ),
                              icon: const Icon(
                                LucideIcons.arrowLeftRight,
                                size: 15,
                              ),
                              label: Text(
                                l10n.convertActionBtn,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: tokens.primary,
                                side: BorderSide(
                                  color: tokens.primary.withValues(alpha: 0.4),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Bottom Spacious Actions (Edit | Delete)
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton.tonalIcon(
                            onPressed: () {
                              Navigator.of(context).pop();
                              EditTransactionSheet.show(
                                context,
                                transaction: item,
                              );
                            },
                            icon: const Icon(LucideIcons.pencil, size: 16),
                            label: Text(
                              l10n.editBtn,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: tokens.primarySoft,
                              foregroundColor: tokens.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final confirmed = await _confirmDeleteDialog(
                                context,
                                title: l10n.deleteTransactionTitle,
                                message: l10n.deleteTransactionMessage,
                              );
                              if (!confirmed || !context.mounted) return;
                              final ok =
                                  await txCtrl.removeTransaction(item.id);
                              if (ok && context.mounted) {
                                Navigator.of(context).pop();
                                showAppToast(context, l10n.toastDeleted);
                              }
                            },
                            icon: Icon(
                              LucideIcons.trash2,
                              size: 16,
                              color: tokens.danger,
                            ),
                            label: Text(
                              l10n.deleteBtn,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: tokens.danger,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              backgroundColor:
                                  tokens.dangerBg.withValues(alpha: 0.45),
                              side: BorderSide(
                                color: tokens.danger.withValues(alpha: 0.35),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ),
      ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    this.value,
    this.valueWidget,
    this.mutedValue = false,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Widget? valueWidget;
  final bool mutedValue;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: tokens.textMuted),
          const SizedBox(width: 9),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: valueWidget ??
                  Text(
                    value ?? '',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight:
                          mutedValue ? FontWeight.w400 : FontWeight.w700,
                      color:
                          mutedValue ? tokens.hintColor : tokens.textPrimary,
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
