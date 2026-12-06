import 'package:expense_tracker/core/constants/app_constants.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/transactions/domain/entities/conversion_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Spacious, easy-to-read Liquid Glass card representing a single USD income
/// on the dedicated Exchange page.
///
/// Designed for older / non-technical users:
/// - Large typography and unmistakable contrast for Remaining vs. Exchanged USD.
/// - Inline recorded exchanges with clear one-tap Delete action.
/// - Blocks starting an exchange when 100% of the USD amount is already
///   exchanged, displaying a clear "Fully exchanged to SYP" completion banner.
class UsdIncomeExchangeCard extends StatelessWidget {
  const UsdIncomeExchangeCard({
    required this.item,
    required this.languageCode,
    required this.onExchangeTap,
    required this.onDeleteConversionTap,
    super.key,
  });

  final TransactionEntity item;
  final String languageCode;
  final VoidCallback onExchangeTap;
  final ValueChanged<ConversionEntity> onDeleteConversionTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;
    final isFullyExchanged =
        item.remainingUSD <= AppConstants.conversionTolerance;
    final pct = item.conversionPercentage;

    return GlassCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header: Category Icon + Name + Date + Total Original USD
          Row(
            children: [
              CategoryIconBadge(
                category: item.category,
                size: 46,
                iconSize: 21,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      CategoryStyles.displayTitle(item, l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.formatUtcDate(
                        item.date,
                        languageCode: languageCode,
                      ),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      l10n.originalAmountLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: tokens.textMuted,
                      ),
                    ),
                    LtrNumberText(
                      AppFormatters.formatUsd(item.amount),
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: tokens.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 2. Clear Side-by-Side Remaining USD & Exchanged Summary
          Row(
            children: [
              Expanded(
                child: _MetricBox(
                  label: l10n.remainingAmountLabel,
                  value: AppFormatters.formatUsd(item.remainingUSD),
                  valueColor: isFullyExchanged ? tokens.textMuted : tokens.income,
                  bgColor: isFullyExchanged ? tokens.glassSoft : tokens.incomeBg,
                  borderColor: isFullyExchanged
                      ? tokens.glassBorderSubtle
                      : tokens.incomeBorder,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricBox(
                  label: l10n.exchangedAmountLabel,
                  value: AppFormatters.formatUsd(item.convertedUSD),
                  subtitle: item.convertedSYP > 0
                      ? AppFormatters.formatSyp(
                          item.convertedSYP,
                          languageCode: languageCode,
                        )
                      : null,
                  valueColor: tokens.primary,
                  bgColor: tokens.glassSoft,
                  borderColor: tokens.glassBorderSubtle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 3. Clear Progress Bar + Percentage
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (pct / 100).clamp(0.0, 1.0),
                    minHeight: 9,
                    backgroundColor: tokens.glassBorderSubtle,
                    valueColor: AlwaysStoppedAnimation<Color>(tokens.income),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              LtrNumberText(
                '$pct%',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: tokens.income,
                ),
              ),
            ],
          ),

          // 4. Inline Recorded Exchanges List with Easy Delete Button
          if (item.conversions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: tokens.glassBorderSubtle),
            const SizedBox(height: 12),
            Text(
              l10n.convertHistoryLabel,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: tokens.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            ...item.conversions.map((c) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: tokens.glassSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: tokens.glassBorderSubtle),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LtrNumberText(
                            '${AppFormatters.formatUsd(c.usdAmount)}  →  '
                            '${AppFormatters.formatSyp(c.sypAmount, languageCode: languageCode)}',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              LtrNumberText(
                                '1\$ = ${AppFormatters.formatRate(c.exchangeRate)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.primary,
                                ),
                              ),
                              Text(
                                '  ·  ',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: tokens.textMuted,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  AppFormatters.formatUtcDate(
                                    c.date,
                                    languageCode: languageCode,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (c.notes.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              c.notes.trim(),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: tokens.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: l10n.removeConversionAria,
                      child: InkWell(
                        onTap: () => onDeleteConversionTap(c),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: tokens.dangerBg.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: tokens.danger.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Icon(
                            LucideIcons.trash2,
                            size: 17,
                            color: tokens.danger,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],

          const SizedBox(height: 14),

          // 5. Primary Action OR Full-Exchange Blocked Banner
          if (isFullyExchanged)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: tokens.incomeBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tokens.incomeBorder),
              ),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.circleCheck,
                    size: 22,
                    color: tokens.income,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.fullyExchangedBadge,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: tokens.income,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.fullyExchangedNotice,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: onExchangeTap,
                icon: const Icon(LucideIcons.arrowLeftRight, size: 18),
                label: Text(
                  l10n.convertActionBtn,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.bgColor,
    required this.borderColor,
    this.subtitle,
  });

  final String label;
  final String value;
  final String? subtitle;
  final Color valueColor;
  final Color bgColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: tokens.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: LtrNumberText(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: valueColor,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: LtrNumberText(
                subtitle!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: tokens.textMuted,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
