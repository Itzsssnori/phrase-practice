import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';

/// Official Phrase Practice logo mark.
///
/// Renders the official book emblem (`Icons.auto_stories_rounded`) inside an
/// elevated circular orb with diffused tinted shadow, optionally surrounded by
/// whisper-thin concentric ripple rings for loading states.
class AppBrandLogo extends StatefulWidget {
  final double size;
  final bool animatePulse;

  const AppBrandLogo({
    super.key,
    this.size = 76.0,
    this.animatePulse = false,
  });

  @override
  State<AppBrandLogo> createState() => _AppBrandLogoState();
}

class _AppBrandLogoState extends State<AppBrandLogo>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.animatePulse) {
      _initAnimation();
    }
  }

  @override
  void didUpdateWidget(covariant AppBrandLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animatePulse && _controller == null) {
      _initAnimation();
    } else if (!widget.animatePulse && _controller != null) {
      _controller?.dispose();
      _controller = null;
    }
  }

  void _initAnimation() {
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final iconSize = widget.size * 0.44;

    final orbColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = (isDark ? AppColors.darkBorder : AppColors.lightBorder)
        .withValues(alpha: 0.65);
    final iconColor = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final shadowColor = iconColor.withValues(alpha: isDark ? 0.24 : 0.14);

    final logoOrb = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: orbColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: borderColor,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 28,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(
        Icons.auto_stories_rounded,
        size: iconSize,
        color: iconColor,
      ),
    );

    if (!widget.animatePulse || _controller == null) {
      return logoOrb;
    }

    final stageSize = widget.size * 1.65;

    return SizedBox(
      width: stageSize,
      height: stageSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _controller!,
            builder: (context, _) {
              return Stack(
                alignment: Alignment.center,
                children: List.generate(3, (index) {
                  final phase = (_controller!.value + index / 3.0) % 1.0;
                  final curved = Curves.easeOutCubic.transform(phase);
                  final scale = 1.0 + (curved * 0.62);
                  final opacity = (1.0 - curved) * (isDark ? 0.34 : 0.26);

                  return Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: Container(
                        width: widget.size,
                        height: widget.size,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: iconColor,
                            width: 1.2,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
          logoOrb,
        ],
      ),
    );
  }
}
