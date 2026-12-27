import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shimmer/shimmer.dart';

/// Smooth GPU-composited staggered slide + fade entrance for cards and rows.
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.delayPerItem = const Duration(milliseconds: 45),
    this.duration = const Duration(milliseconds: 420),
    this.offsetY = 18,
  });

  final Widget child;
  final int index;
  final Duration delayPerItem;
  final Duration duration;
  final double offsetY;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _opacity = curved;
    _slide = Tween<Offset>(
      begin: Offset(0, widget.offsetY / 100),
      end: Offset.zero,
    ).animate(curved);

    final cappedIndex = widget.index.clamp(0, 8);
    final delay = widget.delayPerItem * cappedIndex;
    if (delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: widget.child,
      ),
    );
  }
}

/// Tactile micro-spring press animation with subtle haptic feedback.
class ScaleTapCard extends StatefulWidget {
  const ScaleTapCard({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = 20,
    this.haptic = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;
  final bool haptic;

  @override
  State<ScaleTapCard> createState() => _ScaleTapCardState();
}

class _ScaleTapCardState extends State<ScaleTapCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.972 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: InkWell(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            onTap: widget.onTap == null
                ? null
                : () {
                    if (widget.haptic) {
                      HapticFeedback.selectionClick();
                    }
                    widget.onTap!();
                  },
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Pulsing glowing dot for live statuses (OPEN NOW, LIVE QUEUE, AVAILABLE).
class PulseLiveDot extends StatefulWidget {
  const PulseLiveDot({
    super.key,
    required this.color,
    this.size = 9,
    this.animate = true,
  });

  final Color color;
  final double size;
  final bool animate;

  @override
  State<PulseLiveDot> createState() => _PulseLiveDotState();
}

class _PulseLiveDotState extends State<PulseLiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PulseLiveDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat(reverse: true);
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final shouldPulse = widget.animate && !reduceMotion;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final glow = shouldPulse ? 0.2 + (_controller.value * 0.45) : 0.0;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color,
            boxShadow: shouldPulse
                ? [
                    BoxShadow(
                      color: widget.color.withValues(alpha: glow),
                      blurRadius: 8,
                      spreadRadius: 2.5 * _controller.value,
                    ),
                  ]
                : null,
          ),
        );
      },
    );
  }
}

class AnimatedNumberCounter extends StatelessWidget {
  const AnimatedNumberCounter({
    super.key,
    required this.value,
    this.style,
    this.prefix = '',
    this.suffix = '',
  });

  final int value;
  final TextStyle? style;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: 0, end: value),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) {
        return Text('$prefix$val$suffix', style: style);
      },
    );
  }
}

class ShimmerCardSkeleton extends StatelessWidget {
  const ShimmerCardSkeleton({super.key, this.height = 148});

  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? const Color(0xFF282030) : const Color(0xFFEBE4DE),
      highlightColor:
          isDark ? const Color(0xFF392E44) : const Color(0xFFF9F5F2),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

class ShimmerListPlaceholder extends StatelessWidget {
  const ShimmerListPlaceholder({super.key, this.count = 4, this.height = 136});

  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(
          count,
          (i) => Padding(
            padding: EdgeInsets.only(bottom: i == count - 1 ? 0 : 14),
            child: ShimmerCardSkeleton(height: height),
          ),
        ),
      ),
    );
  }
}
