import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

enum RupakaButtonVariant {
  primary,
  secondary,
  outlined,
  danger,
  text,
}

/// Tombol utama standar Rupaka: `minHeight: 48`, built-in inline loading spinner,
/// efek tekan scale `0.97` (140ms), dan `HapticFeedback.lightImpact()`.
class RupakaButton extends StatefulWidget {
  const RupakaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.variant = RupakaButtonVariant.primary,
    this.isFullWidth = true,
    this.minHeight = AppTheme.minTouchTarget,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final RupakaButtonVariant variant;
  final bool isFullWidth;
  final double minHeight;

  @override
  State<RupakaButton> createState() => _RupakaButtonState();
}

class _RupakaButtonState extends State<RupakaButton> {
  bool _isPressed = false;

  bool get _isInteractive => widget.onPressed != null && !widget.isLoading;

  void _handleTap() {
    if (!_isInteractive) return;
    HapticFeedback.lightImpact();
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.rupakaColors;
    final textTheme = Theme.of(context).textTheme;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final (Color bg, Color fg, BorderSide side) = switch (widget.variant) {
      RupakaButtonVariant.primary => (
          colors.primary,
          colors.onPrimary,
          BorderSide.none,
        ),
      RupakaButtonVariant.secondary => (
          colors.surfaceVariant,
          colors.textPrimary,
          BorderSide(color: colors.border),
        ),
      RupakaButtonVariant.outlined => (
          Colors.transparent,
          colors.textPrimary,
          BorderSide(color: colors.border),
        ),
      RupakaButtonVariant.danger => (
          colors.danger,
          colors.onPrimary,
          BorderSide.none,
        ),
      RupakaButtonVariant.text => (
          Colors.transparent,
          colors.primary,
          BorderSide.none,
        ),
    };

    final effectiveBg = _isInteractive
        ? bg
        : (widget.variant == RupakaButtonVariant.text ||
                widget.variant == RupakaButtonVariant.outlined
            ? Colors.transparent
            : colors.surfaceVariant);
    final effectiveFg = _isInteractive ? fg : colors.textSecondary;

    final content = Row(
      mainAxisSize: widget.isFullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: effectiveFg,
            ),
          ),
        ] else ...[
          if (widget.icon != null) ...[
            Icon(widget.icon, size: 18, color: effectiveFg),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(color: effectiveFg),
            ),
          ),
        ],
      ],
    );

    final button = Semantics(
      button: true,
      enabled: _isInteractive,
      label: widget.label,
      child: AnimatedScale(
        scale: (_isPressed && _isInteractive && !disableAnimations) ? 0.97 : 1.0,
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Material(
          color: effectiveBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            side: side,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _isInteractive ? _handleTap : null,
            onHighlightChanged: (pressed) {
              if (_isPressed != pressed) {
                setState(() => _isPressed = pressed);
              }
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: widget.isFullWidth
                    ? double.infinity
                    : AppTheme.minTouchTarget,
                minHeight: widget.minHeight,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );

    return widget.isFullWidth
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}
