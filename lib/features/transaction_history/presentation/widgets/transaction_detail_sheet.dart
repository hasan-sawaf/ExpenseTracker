import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_confirm_dialog.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/add_edit_transaction/presentation/views/edit_transaction_sheet.dart';
import 'package:expense_tracker/features/settings/presentation/controllers/app_settings_controller.dart';
import 'package:expense_tracker/features/transaction_history/presentation/controllers/transactions_controller.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Clean, simplified Transaction Detail & Actions bottom sheet opened when
/// tapping any transaction row in History.
///
/// Intentionally uncluttered for easy reading:
/// - Prominent transaction header & native amount
/// - Large, clean centered Date display right in the middle
/// - Optional Note box (shown only when a note exists)
/// - Large, accessible Edit & Delete buttons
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

  Future<bool> _confirmDeleteDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassConfirmDialog.show(
      context,
      title: l10n.deleteTransactionTitle,
      message: l10n.deleteTransactionMessage,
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
            maxWidth: 480,
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: GlassCard(
            enableBlur: true,
            blurSigma: 14,
            borderRadius: GlassThemeTokens.modalRadius,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
            child: Obx(() {
              final item =
                  txCtrl.findById(initialTransaction.id) ?? initialTransaction;
              final lang = settingsCtrl.settings.value.locale.languageCode;
              final accent = item.isIncome ? tokens.income : tokens.expense;
              final sign = item.isIncome ? '+' : '−';
              final noteText = item.notes.trim();

              final primaryAmt = item.currency == CurrencyCode.syp
                  ? '$sign${AppFormatters.formatSyp(item.amount, languageCode: lang)}'
                  : '$sign${AppFormatters.formatUsd(item.amount)}';

              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Drag handle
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

                    // Header Row
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.transactionDetailsTitle,
                            style: TextStyle(
                              fontSize: 18,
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

                    // Clean Native-Amount Hero Card
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 20,
                      ),
                      decoration: BoxDecoration(
                        color:
                            item.isIncome ? tokens.incomeBg : tokens.expenseBg,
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
                            size: 50,
                            iconSize: 23,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            CategoryStyles.displayTitle(item, l10n),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          LtrNumberText(
                            primaryAmt,
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Big, Clean Centered Date Display in the Middle
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 18,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.glassSoft,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: tokens.glassBorderSubtle),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.calendar,
                                size: 16,
                                color: tokens.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                l10n.dateLabel,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            AppFormatters.formatUtcDate(
                              item.date,
                              languageCode: lang,
                            ),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Optional Note Box (shown ONLY when a note exists)
                    if (noteText.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: tokens.glassSoft,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: tokens.glassBorderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.fileText,
                                  size: 15,
                                  color: tokens.primary,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  l10n.notesLabel,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              noteText,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.45,
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 22),

                    // Spacious, Senior-Friendly Actions (Edit | Delete)
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: FilledButton.tonalIcon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                EditTransactionSheet.show(
                                  context,
                                  transaction: item,
                                );
                              },
                              icon: const Icon(LucideIcons.pencil, size: 18),
                              label: Text(
                                l10n.editBtn,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.primarySoft,
                                foregroundColor: tokens.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(15),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final confirmed =
                                    await _confirmDeleteDialog(context);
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
                                size: 18,
                                color: tokens.danger,
                              ),
                              label: Text(
                                l10n.deleteBtn,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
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
                                  borderRadius: BorderRadius.circular(15),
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
