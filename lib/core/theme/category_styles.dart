import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Visual styling metadata for income categories and expenses.
@immutable
class CategoryStyle {
  const CategoryStyle({
    required this.color,
    required this.pillForeground,
    required this.icon,
  });

  final Color color;
  final Color pillForeground;
  final IconData icon;

  Color get pillBackground => color.withValues(alpha: 0.16);
}

/// Maps the 3 income categories (`salary`, `gift`, `other`), the clean expense
/// badge style, and the chart color palette for title-grouped expense breakdowns.
abstract final class CategoryStyles {
  static const CategoryStyle expenseStyle = CategoryStyle(
    color: Color(0xFFE11D48),
    pillForeground: Color(0xFFBE123C),
    icon: LucideIcons.receipt,
  );

  static const Map<TransactionCategory, CategoryStyle> _incomeStyles = {
    TransactionCategory.salary: CategoryStyle(
      color: Color(0xFF10B981),
      pillForeground: Color(0xFF047857),
      icon: LucideIcons.briefcase,
    ),
    TransactionCategory.gift: CategoryStyle(
      color: Color(0xFFF43F5E),
      pillForeground: Color(0xFFBE123C),
      icon: LucideIcons.gift,
    ),
    TransactionCategory.other: CategoryStyle(
      color: Color(0xFF3B82F6),
      pillForeground: Color(0xFF1D4ED8),
      icon: LucideIcons.wallet,
    ),
  };

  /// Harmonious chart colors for title-grouped expense breakdown slices.
  static const List<Color> breakdownPalette = [
    Color(0xFF2563EB), // Royal Blue
    Color(0xFFE11D48), // Rose
    Color(0xFFF59E0B), // Amber
    Color(0xFF10B981), // Emerald
    Color(0xFF8B5CF6), // Violet
    Color(0xFF06B6D4), // Cyan
    Color(0xFFEC4899), // Pink
    Color(0xFF64748B), // Slate
  ];

  static Color breakdownColorAt(int index) =>
      breakdownPalette[index % breakdownPalette.length];

  static CategoryStyle of(TransactionCategory? category) {
    if (category == null) return expenseStyle;
    return _incomeStyles[category] ?? _incomeStyles[TransactionCategory.other]!;
  }

  static String localizedLabel(
    TransactionCategory category,
    AppLocalizations l10n,
  ) {
    return switch (category) {
      TransactionCategory.salary => l10n.catSalary,
      TransactionCategory.gift => l10n.catGift,
      TransactionCategory.other => l10n.catOther,
    };
  }

  /// Display title for any transaction:
  /// - Expenses show their user-entered title.
  /// - Incomes show their localized category name (`Salary`, `Gift`, `Other`).
  static String displayTitle(TransactionEntity tx, AppLocalizations l10n) {
    if (tx.isIncome) {
      return localizedLabel(tx.incomeCategory, l10n);
    }
    final trimmed = tx.title.trim();
    return trimmed.isNotEmpty ? trimmed : l10n.typeExpense;
  }
}
