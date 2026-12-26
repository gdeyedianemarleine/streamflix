import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';

/// Tuile média interactive prenant en charge la navigation TV/D-pad,
/// le survol à la souris, le focus tactile et les lecteurs d'écran.
class FocusableMediaTile extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final String? semanticLabel;
  final BorderRadius? borderRadius;

  const FocusableMediaTile({
    super.key,
    required this.child,
    required this.onTap,
    this.semanticLabel,
    this.borderRadius,
  });

  @override
  State<FocusableMediaTile> createState() => _FocusableMediaTileState();
}

class _FocusableMediaTileState extends State<FocusableMediaTile> {
  late final FocusNode _focusNode;
  bool _isFocused = false;
  bool _isHovered = false;
  bool _isPressed = false;

  static const Duration _animationDuration = Duration(milliseconds: 180);
  static const Curve _animationCurve = Curves.easeOutCubic;

  static const Map<ShortcutActivator, Intent> _shortcuts =
      <ShortcutActivator, Intent>{
    SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
    SingleActivator(LogicalKeyboardKey.gameButtonA): ActivateIntent(),
  };

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode(
      debugLabel: widget.semanticLabel ?? 'FocusableMediaTile',
    );
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _handleActivate() {
    if (!_focusNode.hasFocus && _focusNode.canRequestFocus) {
      _focusNode.requestFocus();
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final BorderRadius resolvedRadius =
        widget.borderRadius ?? BorderRadius.circular(12);
    final bool isHighlighted = _isFocused || _isHovered || _isPressed;
    final String? customLabel = widget.semanticLabel?.trim();
    final String effectiveLabel =
        (customLabel != null && customLabel.isNotEmpty)
            ? customLabel
            : 'Contenu multimédia';

    return Semantics(
      container: true,
      button: true,
      enabled: true,
      focusable: true,
      focused: _isFocused,
      label: effectiveLabel,
      hint: 'Appuyez pour ouvrir',
      onTapHint: 'Ouvrir',
      onTap: _handleActivate,
      child: FocusableActionDetector(
        focusNode: _focusNode,
        mouseCursor: SystemMouseCursors.click,
        shortcuts: _shortcuts,
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _handleActivate();
              return null;
            },
          ),
        },
        onFocusChange: (bool focused) {
          if (_isFocused != focused) {
            setState(() => _isFocused = focused);
          }
        },
        onShowHoverHighlight: (bool hovered) {
          if (_isHovered != hovered) {
            setState(() => _isHovered = hovered);
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) {
            if (!_focusNode.hasFocus && _focusNode.canRequestFocus) {
              _focusNode.requestFocus();
            }
            if (!_isPressed) {
              setState(() => _isPressed = true);
            }
          },
          onTapUp: (_) {
            if (_isPressed) {
              setState(() => _isPressed = false);
            }
          },
          onTapCancel: () {
            if (_isPressed) {
              setState(() => _isPressed = false);
            }
          },
          onTap: _handleActivate,
          child: AnimatedScale(
            scale: isHighlighted ? 1.05 : 1.0,
            duration: _animationDuration,
            curve: _animationCurve,
            child: AnimatedContainer(
              duration: _animationDuration,
              curve: _animationCurve,
              decoration: BoxDecoration(
                borderRadius: resolvedRadius,
                boxShadow: isHighlighted
                    ? <BoxShadow>[
                        BoxShadow(
                          color: AppTheme.primaryRed.withValues(alpha: 0.55),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                        BoxShadow(
                          color: AppTheme.primaryRed.withValues(alpha: 0.25),
                          blurRadius: 28,
                          spreadRadius: 4,
                        ),
                      ]
                    : const <BoxShadow>[],
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: resolvedRadius,
                border: Border.all(
                  color:
                      isHighlighted ? AppTheme.primaryRed : Colors.transparent,
                  width: 2.5,
                ),
              ),
              child: ClipRRect(
                borderRadius: resolvedRadius,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
