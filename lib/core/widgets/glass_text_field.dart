import 'package:expense_tracker/core/l10n/app_localizations.dart';
import 'package:expense_tracker/core/theme/app_theme.dart';
import 'package:expense_tracker/core/theme/glass_tokens.dart';
import 'package:expense_tracker/core/utils/bidi_text_helper.dart';
import 'package:expense_tracker/core/widgets/keyboard_dismiss_scope.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Polished Liquid Glass text field with:
/// - Soft gray hint text (never solid black)
/// - Bundled `Cairo` + `PlusJakartaSans` font & fallback across all locales
/// - Automatic UAX #9 first-strong bidirectional (`RTL`/`LTR`) detection and
///   alignment unless [textDirection] is explicitly constrained
/// - Smooth focus border, fill tint, and outer glow animation
/// - Animated prefix icon highlight & password/clear trailing toggles
/// - Smooth inline error reveal without harsh layout jumps
class GlassTextField extends StatefulWidget {
  const GlassTextField({
    required this.controller,
    this.label,
    this.hintText,
    this.errorText,
    this.prefixIcon,
    this.suffix,
    this.isPassword = false,
    this.showClearButton = false,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.autofillHints,
    this.textDirection,
    this.textAlign,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.enabled = true,
    this.autofocus = false,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.onCleared,
    this.style,
    this.contentPadding,
    this.fillColor,
    super.key,
  });

  final TextEditingController controller;
  final String? label;
  final String? hintText;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool isPassword;
  final bool showClearButton;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final TextDirection? textDirection;
  final TextAlign? textAlign;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final bool enabled;
  final bool autofocus;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onCleared;
  final TextStyle? style;
  final EdgeInsetsGeometry? contentPadding;
  final Color? fillColor;

  @override
  State<GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<GlassTextField> {
  late FocusNode _focusNode;
  bool _ownsFocusNode = false;
  bool _isFocused = false;
  bool _obscureText = false;
  bool _hasText = false;
  TextDirection? _detectedTextDirection;

  @override
  void initState() {
    super.initState();
    _obscureText = widget.isPassword;
    _hasText = widget.controller.text.isNotEmpty;
    _detectedTextDirection =
        BidiTextHelper.detectFirstStrongDirection(widget.controller.text);
    if (widget.focusNode != null) {
      _focusNode = widget.focusNode!;
    } else {
      _focusNode = FocusNode();
      _ownsFocusNode = true;
    }
    _focusNode.addListener(_handleFocusChange);
    widget.controller.addListener(_handleTextChange);
  }

  @override
  void didUpdateWidget(covariant GlassTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleTextChange);
      widget.controller.addListener(_handleTextChange);
      _hasText = widget.controller.text.isNotEmpty;
      _detectedTextDirection =
          BidiTextHelper.detectFirstStrongDirection(widget.controller.text);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      _focusNode.removeListener(_handleFocusChange);
      if (_ownsFocusNode) {
        _focusNode.dispose();
        _ownsFocusNode = false;
      }
      if (widget.focusNode != null) {
        _focusNode = widget.focusNode!;
      } else {
        _focusNode = FocusNode();
        _ownsFocusNode = true;
      }
      _focusNode.addListener(_handleFocusChange);
      _isFocused = _focusNode.hasFocus;
    }
  }

  void _handleFocusChange() {
    if (_isFocused != _focusNode.hasFocus) {
      setState(() => _isFocused = _focusNode.hasFocus);
    }
  }

  void _handleTextChange() {
    final text = widget.controller.text;
    final nextHasText = text.isNotEmpty;
    final nextDetected = BidiTextHelper.detectFirstStrongDirection(text);
    if (_hasText != nextHasText || _detectedTextDirection != nextDetected) {
      setState(() {
        _hasText = nextHasText;
        _detectedTextDirection = nextDetected;
      });
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    widget.controller.removeListener(_handleTextChange);
    if (_ownsFocusNode) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final l10n = AppLocalizations.of(context);
    final hasError =
        widget.errorText != null && widget.errorText!.trim().isNotEmpty;

    final borderColor = hasError
        ? tokens.danger
        : _isFocused
            ? tokens.primary
            : tokens.glassBorderSubtle;

    final iconColor = hasError
        ? tokens.danger
        : _isFocused
            ? tokens.primary
            : tokens.hintColor;

    final labelColor = hasError
        ? tokens.danger
        : _isFocused
            ? tokens.primary
            : tokens.textMuted;

    final glowColor = hasError ? tokens.danger : tokens.primary;

    Widget? trailing;
    if (widget.isPassword) {
      trailing = IconButton(
        onPressed: () => setState(() => _obscureText = !_obscureText),
        tooltip: _obscureText
            ? l10n.showPasswordTooltip
            : l10n.hidePasswordTooltip,
        visualDensity: VisualDensity.compact,
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: FadeTransition(opacity: anim, child: child)),
          child: Icon(
            _obscureText ? LucideIcons.eye : LucideIcons.eyeOff,
            key: ValueKey<bool>(_obscureText),
            size: 18,
            color: _isFocused ? tokens.primary : tokens.hintColor,
          ),
        ),
      );
    } else if (widget.showClearButton) {
      trailing = AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        child: _hasText
            ? IconButton(
                key: const ValueKey('clear-btn'),
                onPressed: () {
                  widget.controller.clear();
                  widget.onChanged?.call('');
                  widget.onCleared?.call();
                },
                tooltip: l10n.clearFieldTooltip,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  LucideIcons.x,
                  size: 16,
                  color: tokens.hintColor,
                ),
              )
            : const SizedBox.shrink(key: ValueKey('clear-empty')),
      );
    } else if (widget.suffix != null) {
      trailing = widget.suffix;
    }

    final contextDirection = Directionality.of(context);
    final isArabicLocale =
        Localizations.maybeLocaleOf(context)?.languageCode == 'ar' ||
            contextDirection == TextDirection.rtl;
    final defaultTextStyle = DefaultTextStyle.of(context).style;
    final themeBodyStyle = Theme.of(context).textTheme.bodyMedium;
    final appFontFamily = defaultTextStyle.fontFamily ??
        themeBodyStyle?.fontFamily ??
        AppTheme.fontFamilyFor(isArabic: isArabicLocale);
    final appFontFallback = AppTheme.mergeFontFamilyFallback(
      primaryFontFamily: appFontFamily,
      existing: defaultTextStyle.fontFamilyFallback ??
          themeBodyStyle?.fontFamilyFallback,
    );

    final resolvedLayout = BidiTextHelper.resolveInputLayout(
      text: widget.controller.text,
      fallbackDirection: contextDirection,
      hintText: widget.hintText,
      explicitDirection: widget.textDirection,
      explicitAlign: widget.textAlign,
    );
    final hintDirection = widget.textDirection ??
        BidiTextHelper.detectFirstStrongDirection(widget.hintText) ??
        contextDirection;

    final baseInputStyle = widget.style ??
        TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: tokens.textPrimary,
        );
    final effectiveInputFamily = baseInputStyle.fontFamily ?? appFontFamily;
    final resolvedInputStyle = baseInputStyle.copyWith(
      fontFamily: effectiveInputFamily,
      fontFamilyFallback: AppTheme.mergeFontFamilyFallback(
        primaryFontFamily: effectiveInputFamily,
        existing: baseInputStyle.fontFamilyFallback ?? appFontFallback,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null && widget.label!.isNotEmpty) ...[
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 180),
            style: defaultTextStyle.copyWith(
              fontFamily: appFontFamily,
              fontFamilyFallback: appFontFallback,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
            child: Text(widget.label!),
          ),
          const SizedBox(height: 7),
        ],
        TextFieldTapRegion(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: widget.enabled ? _focusNode.requestFocus : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: _isFocused
                    ? (widget.fillColor ?? tokens.inputFocusFill)
                    : (widget.fillColor ?? tokens.inputFill),
                borderRadius:
                    BorderRadius.circular(GlassThemeTokens.inputRadius),
                border: Border.all(
                  color: borderColor,
                  width: _isFocused || hasError ? 1.7 : 1.0,
                ),
                boxShadow: [
                  if (_isFocused || hasError)
                    BoxShadow(
                      color: glowColor.withValues(alpha: 0.14),
                      blurRadius: 14,
                      spreadRadius: 1,
                      offset: const Offset(0, 2),
                    ),
                ],
              ),
              child: Row(
                crossAxisAlignment: widget.maxLines > 1
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  if (widget.prefixIcon != null)
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: 14,
                        end: 4,
                        top: widget.maxLines > 1 ? 14 : 0,
                      ),
                      child: TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: iconColor),
                        duration: const Duration(milliseconds: 180),
                        builder: (context, color, _) => Icon(
                          widget.prefixIcon,
                          size: 18,
                          color: color,
                        ),
                      ),
                    ),
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      autofocus: widget.autofocus,
                      obscureText: _obscureText,
                      keyboardType: widget.keyboardType,
                      textInputAction: widget.textInputAction,
                      inputFormatters: widget.inputFormatters,
                      autofillHints: widget.autofillHints,
                      textDirection: resolvedLayout.textDirection,
                      textAlign: resolvedLayout.textAlign,
                      maxLines: widget.isPassword ? 1 : widget.maxLines,
                      minLines: widget.isPassword ? 1 : widget.minLines,
                      maxLength: widget.maxLength,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      onTapOutside: (_) => dismissKeyboard(node: _focusNode),
                      style: resolvedInputStyle,
                      cursorColor: tokens.primary,
                      decoration: InputDecoration(
                        hintText: widget.hintText,
                        hintTextDirection: hintDirection,
                        hintStyle: TextStyle(
                          fontFamily: appFontFamily,
                          fontFamilyFallback: appFontFallback,
                          color: tokens.hintColor,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w400,
                        ),
                        counterText: '',
                        filled: false,
                        isDense: false,
                        contentPadding: widget.contentPadding ??
                            EdgeInsetsDirectional.only(
                              start: widget.prefixIcon != null ? 8 : 16,
                              end: trailing != null ? 4 : 16,
                              top: 15,
                              bottom: 15,
                            ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                      ),
                    ),
                  ),
                  if (trailing != null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: trailing,
                    ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: AlignmentDirectional.topStart,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: hasError ? 1 : 0,
            child: hasError
                ? Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4, right: 4),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.circleAlert,
                          size: 13.5,
                          color: tokens.danger,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            widget.errorText!,
                            style: TextStyle(
                              fontFamily: appFontFamily,
                              fontFamilyFallback: appFontFallback,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: tokens.danger,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}
