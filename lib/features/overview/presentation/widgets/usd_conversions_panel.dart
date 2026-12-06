import 'package:expense_tracker/core/constants/app_assets.dart';
import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/category_styles.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/formatters.dart';
import 'package:expense_tracker/core/widgets/app_illustration.dart';
import 'package:expense_tracker/core/widgets/glass_card.dart';
import 'package:expense_tracker/core/widgets/glass_controls.dart';
import 'package:expense_tracker/core/widgets/ltr_number_text.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Displays this month's USD income entries with conversion progress bars,
/// exchange-rate chips, remaining USD balance, and quick Convert triggers.
class UsdConversionsPanel extends StatelessWidget {
  const UsdConversionsPanel({
    required this.usdIncomes,
    required this.languageCode,
    required this.onConvertTap,
    super.key,
  });

  final List<TransactionEntity> usdIncomes;
  final String languageCode;
  final ValueChanged<TransactionEntity> onConvertTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.glass;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.arrowLeftRight, size: 18, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.usdConversionsTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (usdIncomes.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIllustration(
                    assetPath: AppAssets.emptyExchanges,
                    size: 108,
                    haloColor: tokens.income,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.noUsdIncomes,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, color: tokens.textMuted),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final cols = constraints.maxWidth >= 680 ? 2 : 1;
                final spacing = 12.0;
                final cardWidth =
                    (constraints.maxWidth - (spacing * (cols - 1))) / cols;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: usdIncomes.map((item) {
                    return SizedBox(
                      width: cardWidth,
                      child: _UsdIncomeConversionCard(
                        item: item,
                        languageCode: languageCode,
                        l10n: l10n,
                        onConvertTap: () => onConvertTap(item),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _UsdIncomeConversionCard extends StatelessWidget {
  const _UsdIncomeConversionCard({
    required this.item,
    required this.languageCode,
    required this.l10n,
    required this.onConvertTap,
  });

  final TransactionEntity item;
  final String languageCode;
  final AppLocalizations l10n;
  final VoidCallback onConvertTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final pct = item.conversionPercentage;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.glassSoft,
        borderRadius: BorderRadius.circular(GlassThemeTokens.innerCardRadius),
        border: Border.all(color: tokens.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  CategoryStyles.displayTitle(item, l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GlassPillButton(
                label: l10n.convertActionBtn,
                icon: LucideIcons.arrowLeftRight,
                compact: true,
                onTap: onConvertTap,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (pct / 100).clamp(0.0, 1.0),
              minHeight: 7,
              backgroundColor: tokens.glassBorderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(tokens.income),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.convertedSummary(
              AppFormatters.formatUsd(item.convertedUSD),
              AppFormatters.formatUsd(item.amount),
              AppFormatters.formatSyp(
                item.convertedSYP,
                languageCode: languageCode,
              ),
            ),
            style: TextStyle(fontSize: 12, color: tokens.textMuted),
          ),
          const SizedBox(height: 2),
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
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: item.conversions.map((c) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.primarySoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: tokens.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: LtrNumberText(
                    '${AppFormatters.formatUsd(c.usdAmount)} @ '
                    '${AppFormatters.formatRate(c.exchangeRate)} → '
                    '${AppFormatters.formatSyp(c.sypAmount, languageCode: languageCode)}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tokens.primary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
