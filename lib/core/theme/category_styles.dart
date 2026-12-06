import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_entity.dart';
import 'package:expense_tracker/features/transactions/domain/entities/transaction_enums.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Visual styling metadata for a [TransactionCategory].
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

/// Maps all 13 categories to their exact web-app colors, Lucide icons, and localized labels.
abstract final class CategoryStyles {
  static const Map<TransactionCategory, CategoryStyle> _styles = {
    TransactionCategory.food: CategoryStyle(
      color: Color(0xFFF59E0B),
      pillForeground: Color(0xFFB45309),
      icon: LucideIcons.utensils,
    ),
    TransactionCategory.transport: CategoryStyle(
      color: Color(0xFF3B82F6),
      pillForeground: Color(0xFF1D4ED8),
      icon: LucideIcons.car,
    ),
    TransactionCategory.utilities: CategoryStyle(
      color: Color(0xFF6366F1),
      pillForeground: Color(0xFF4338CA),
      icon: LucideIcons.zap,
    ),
    TransactionCategory.entertainment: CategoryStyle(
      color: Color(0xFFC026D3),
      pillForeground: Color(0xFFA21CAF),
      icon: LucideIcons.tv,
    ),
    TransactionCategory.shopping: CategoryStyle(
      color: Color(0xFFEC4899),
      pillForeground: Color(0xFFBE185D),
      icon: LucideIcons.shoppingBag,
    ),
    TransactionCategory.health: CategoryStyle(
      color: Color(0xFF14B8A6),
      pillForeground: Color(0xFF0F766E),
      icon: LucideIcons.heart,
    ),
    TransactionCategory.education: CategoryStyle(
      color: Color(0xFF8B5CF6),
      pillForeground: Color(0xFF6D28D9),
      icon: LucideIcons.graduationCap,
    ),
    TransactionCategory.salary: CategoryStyle(
      color: Color(0xFF10B981),
      pillForeground: Color(0xFF047857),
      icon: LucideIcons.briefcase,
    ),
    TransactionCategory.freelance: CategoryStyle(
      color: Color(0xFF06B6D4),
      pillForeground: Color(0xFF0E7490),
      icon: LucideIcons.laptop,
    ),
    TransactionCategory.business: CategoryStyle(
      color: Color(0xFF0EA5E9),
      pillForeground: Color(0xFF0369A1),
      icon: LucideIcons.building2,
    ),
    TransactionCategory.gift: CategoryStyle(
      color: Color(0xFFF43F5E),
      pillForeground: Color(0xFFBE123C),
      icon: LucideIcons.gift,
    ),
    TransactionCategory.investment: CategoryStyle(
      color: Color(0xFF22C55E),
      pillForeground: Color(0xFF15803D),
      icon: LucideIcons.trendingUp,
    ),
    TransactionCategory.other: CategoryStyle(
      color: Color(0xFF64748B),
      pillForeground: Color(0xFF475569),
      icon: LucideIcons.ellipsis,
    ),
  };

  static CategoryStyle of(TransactionCategory category) =>
      _styles[category] ?? _styles[TransactionCategory.other]!;

  static String localizedLabel(
    TransactionCategory category,
    AppLocalizations l10n,
  ) {
    return switch (category) {
      TransactionCategory.food => l10n.catFood,
      TransactionCategory.transport => l10n.catTransport,
      TransactionCategory.utilities => l10n.catUtilities,
      TransactionCategory.entertainment => l10n.catEntertainment,
      TransactionCategory.shopping => l10n.catShopping,
      TransactionCategory.health => l10n.catHealth,
      TransactionCategory.education => l10n.catEducation,
      TransactionCategory.salary => l10n.catSalary,
      TransactionCategory.freelance => l10n.catFreelance,
      TransactionCategory.business => l10n.catBusiness,
      TransactionCategory.gift => l10n.catGift,
      TransactionCategory.investment => l10n.catInvestment,
      TransactionCategory.other => l10n.catOther,
    };
  }

  /// Display title for any transaction:
  /// - Expenses show their user-entered title (falling back to category if empty).
  /// - Incomes always show their localized category name (no separate title field).
  static String displayTitle(TransactionEntity tx, AppLocalizations l10n) {
    if (tx.isIncome || tx.title.trim().isEmpty) {
      return localizedLabel(tx.category, l10n);
    }
    return tx.title.trim();
  }
}
