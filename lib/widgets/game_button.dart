import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../services/audio_service.dart';

enum GameButtonVariant { primary, secondary, ghost, danger }

class GameButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final GameButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;
  final double? width;
  final double height;
  final EdgeInsetsGeometry? padding;

  const GameButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = GameButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.width,
    this.height = 56,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDisabled = onPressed == null || isLoading;

    final Widget child = Row(
      mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading)
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                _getForegroundColor(theme),
              ),
            ),
          )
        else if (icon != null) ...[
          Icon(icon, size: 20),
          const SizedBox(width: 8),
        ],
        if (!isLoading || icon != null)
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: _getForegroundColor(theme),
                ),
              ),
            ),
          ),
      ],
    );

    final button = _buildButton(theme, child, isDisabled);

    if (isFullWidth) {
      return SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: button,
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: width ?? 200, minHeight: height),
      child: button,
    );
  }

  Widget _buildButton(ThemeData theme, Widget child, bool isDisabled) {
    switch (variant) {
      case GameButtonVariant.primary:
        return ElevatedButton(
          onPressed: isDisabled ? null : _handlePress,
          style: ElevatedButton.styleFrom(
            backgroundColor: isDisabled
                ? OceanTheme.midBlue
                : OceanTheme.lagoonBlue,
            foregroundColor: OceanTheme.foamWhite,
            padding:
                padding ??
                const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: isDisabled ? 0 : 4,
            shadowColor: OceanTheme.lagoonBlue.withValues(alpha: 0.4),
          ),
          child: child,
        );

      case GameButtonVariant.secondary:
        return OutlinedButton(
          onPressed: isDisabled ? null : _handlePress,
          style: OutlinedButton.styleFrom(
            foregroundColor: isDisabled
                ? OceanTheme.foamWhite.withValues(alpha: 0.3)
                : OceanTheme.foamWhite,
            side: BorderSide(
              color: isDisabled
                  ? OceanTheme.foamWhite.withValues(alpha: 0.3)
                  : OceanTheme.lagoonBlue,
              width: 2,
            ),
            padding:
                padding ??
                const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: child,
        );

      case GameButtonVariant.ghost:
        return TextButton(
          onPressed: isDisabled ? null : _handlePress,
          style: TextButton.styleFrom(
            foregroundColor: isDisabled
                ? OceanTheme.foamWhite.withValues(alpha: 0.3)
                : OceanTheme.lagoonBlue,
            padding:
                padding ??
                const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: child,
        );

      case GameButtonVariant.danger:
        return ElevatedButton(
          onPressed: isDisabled ? null : _handlePress,
          style: ElevatedButton.styleFrom(
            backgroundColor: isDisabled
                ? OceanTheme.midBlue
                : OceanTheme.coralRed,
            foregroundColor: OceanTheme.foamWhite,
            padding:
                padding ??
                const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: isDisabled ? 0 : 4,
            shadowColor: OceanTheme.coralRed.withValues(alpha: 0.4),
          ),
          child: child,
        );
    }
  }

  void _handlePress() {
    AudioService().play(GameSound.button);
    onPressed?.call();
  }

  Color _getForegroundColor(ThemeData theme) {
    switch (variant) {
      case GameButtonVariant.primary:
      case GameButtonVariant.danger:
        return OceanTheme.foamWhite;
      case GameButtonVariant.secondary:
        return onPressed == null
            ? OceanTheme.foamWhite.withValues(alpha: 0.3)
            : OceanTheme.foamWhite;
      case GameButtonVariant.ghost:
        return OceanTheme.lagoonBlue;
    }
  }
}
