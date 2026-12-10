import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'main.dart';

class LauncherFlyIn extends StatefulWidget {
  final Widget child;
  final int index;
  final double offsetY;
  const LauncherFlyIn({super.key, required this.child, required this.index, this.offsetY = 38});

  @override
  State<LauncherFlyIn> createState() => _LauncherFlyInState();
}

class _LauncherFlyInState extends State<LauncherFlyIn> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 580));
    _opacity = CurvedAnimation(parent: _ctrl, curve: const Interval(0.0, 0.65, curve: Curves.easeOut));
    _scale = Tween<double>(begin: 0.90, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _slide = Tween<Offset>(begin: Offset(0, widget.offsetY), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));

    Future.delayed(Duration(milliseconds: 50 * widget.index.clamp(0, 10)), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(
          offset: _slide.value,
          child: Transform.scale(scale: _scale.value, child: child),
        ),
      ),
      child: widget.child,
    );
  }
}

class BouncyPress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  const BouncyPress({super.key, required this.child, this.onTap, this.onLongPress});

  @override
  State<BouncyPress> createState() => _BouncyPressState();
}

class _BouncyPressState extends State<BouncyPress> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.94).chain(CurveTween(curve: Curves.easeOut)), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 0.94, end: 1.02).chain(CurveTween(curve: Curves.easeOutBack)), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.02, end: 1.0).chain(CurveTween(curve: Curves.easeOut)), weight: 25),
    ]).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _ctrl.animateTo(0.35, duration: const Duration(milliseconds: 90)),
      onTapCancel: () => _ctrl.animateTo(1.0, duration: const Duration(milliseconds: 180)),
      onTap: () {
        if (themeCtrl.hapticsEnabled) HapticFeedback.selectionClick();
        _ctrl.forward(from: 0.0);
        widget.onTap?.call();
      },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              if (themeCtrl.hapticsEnabled) HapticFeedback.heavyImpact();
              _ctrl.forward(from: 0.0);
              widget.onLongPress?.call();
            },
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

class ExpressiveFloatingPill extends StatelessWidget {
  final int currentIndex;
  final int hwLeftCount;
  final ValueChanged<int> onSelect;

  const ExpressiveFloatingPill({
    super.key,
    required this.currentIndex,
    required this.hwLeftCount,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final items = [
      (Icons.home_outlined, Icons.home_rounded, 'Главная'),
      (Icons.book_outlined, Icons.book_rounded, 'Дневник'),
      (Icons.grade_outlined, Icons.grade_rounded, 'Оценки'),
      (Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Календарь'),
    ];
    final alignX = -1.0 + (2.0 / 3.0) * currentIndex.clamp(0, 3);

    return LauncherFlyIn(
      index: 5,
      offsetY: 50,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                height: 66,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh.withOpacity(0.88),
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(color: cs.outlineVariant.withOpacity(0.45), width: 1.2),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 20, offset: const Offset(0, 8)),
                  ],
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemW = constraints.maxWidth / 4;
                    return Stack(
                      children: [
                        AnimatedAlign(
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutBack,
                          alignment: Alignment(alignX, 0),
                          child: Container(
                            width: itemW,
                            height: double.infinity,
                            decoration: BoxDecoration(
                              color: cs.secondaryContainer,
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                        ),
                        Row(
                          children: List.generate(4, (i) {
                            final active = currentIndex == i;
                            return SizedBox(
                              width: itemW,
                              height: double.infinity,
                              child: BouncyPress(
                                onTap: () => onSelect(i),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        AnimatedScale(
                                          scale: active ? 1.12 : 0.96,
                                          duration: const Duration(milliseconds: 300),
                                          curve: Curves.easeOutBack,
                                          child: Icon(
                                            active ? items[i].$2 : items[i].$1,
                                            size: 21,
                                            color: active ? cs.onSecondaryContainer : cs.onSurfaceVariant,
                                          ),
                                        ),
                                        if (i == 1 && hwLeftCount > 0)
                                          Positioned(
                                            right: -7,
                                            top: -4,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                              decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(8)),
                                              child: Text(
                                                '$hwLeftCount',
                                                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w900, color: cs.onPrimary),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      items[i].$3,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                        fontSize: 10.5,
                                        color: active ? cs.onSecondaryContainer : cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


Future<T?> showPixelSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Закрыть',
    barrierColor: Colors.black.withOpacity(0.32),
    transitionDuration: const Duration(milliseconds: 460),
    pageBuilder: (ctx, _, __) {
      final cs = Theme.of(ctx).colorScheme;
      return Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: cs.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(width: 38, height: 4, decoration: BoxDecoration(color: cs.outlineVariant, borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 6),
                Flexible(child: builder(ctx)),
              ],
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeInCubic);
      final sigma = themeCtrl.glassBlur ? (14.0 * anim.value) : 0.0;
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.32), end: Offset.zero).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic)),
          child: FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
            child: child,
          ),
        ),
      );
    },
  );
}


class AnimatedActionIcon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final double size;
  final int trigger;
  final String motion; // 'fly', 'ring', 'spin'
  const AnimatedActionIcon({
    super.key,
    required this.icon,
    required this.color,
    this.size = 20,
    required this.trigger,
    this.motion = 'spin',
  });

  @override
  State<AnimatedActionIcon> createState() => _AnimatedActionIconState();
}

class _AnimatedActionIconState extends State<AnimatedActionIcon> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  }

  @override
  void didUpdateWidget(AnimatedActionIcon old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final t = _ctrl.value;
        if (widget.motion == 'fly') {
          final wave = t < 0.5 ? (t * 2) : ((1.0 - t) * 2);
          return Transform.translate(
            offset: Offset(wave * 10, -wave * 10),
            child: Transform.scale(scale: 1.0 + wave * 0.22, child: child),
          );
        } else if (widget.motion == 'ring') {
          final angle = (t < 0.5 ? (t * 2 - 0.5) : ((1 - t) * 2 - 0.5)) * 0.55;
          return Transform.rotate(angle: t == 0 || t == 1 ? 0 : angle, child: child);
        } else {
          final rot = Curves.easeOutBack.transform(t) * 6.283;
          return Transform.rotate(angle: rot, child: child);
        }
      },
      child: Icon(widget.icon, color: widget.color, size: widget.size),
    );
  }
}
