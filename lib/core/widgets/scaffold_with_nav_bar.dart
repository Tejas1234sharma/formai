import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router/app_routes.dart';
import 'motion.dart';

/// Preserves each tab branch's state while animating fade + slight directional
/// slide when switching tabs.
class AnimatedBranchContainer extends StatefulWidget {
  const AnimatedBranchContainer({
    required this.currentIndex,
    required this.children,
    super.key,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<AnimatedBranchContainer> createState() =>
      _AnimatedBranchContainerState();
}

class _AnimatedBranchContainerState extends State<AnimatedBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int? _previousIndex;
  double _direction = 1.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: KinetiqMotion.tabDuration,
      value: 1.0,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed &&
          _previousIndex != null &&
          mounted) {
        setState(() => _previousIndex = null);
      }
    });
  }

  @override
  void didUpdateWidget(covariant AnimatedBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _previousIndex = oldWidget.currentIndex;
      _direction = widget.currentIndex > oldWidget.currentIndex ? 1.0 : -1.0;
      unawaited(_controller.forward(from: 0.0));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          _buildBranch(i, widget.children[i]),
      ],
    );
  }

  Widget _buildBranch(int index, Widget child) {
    final isCurrent = index == widget.currentIndex;
    final isPrevious = index == _previousIndex;
    final isVisible = isCurrent || isPrevious;

    if (!isVisible) {
      return Offstage(
        offstage: true,
        child: TickerMode(enabled: false, child: child),
      );
    }

    if (!isCurrent && isPrevious) {
      return IgnorePointer(
        child: ExcludeSemantics(
          child: AnimatedBuilder(
            animation: _controller,
            child: TickerMode(enabled: false, child: child),
            builder: (context, inner) {
              final t = KinetiqMotion.curve.transform(_controller.value);
              return Opacity(opacity: (1.0 - t).clamp(0.0, 1.0), child: inner);
            },
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      child: TickerMode(enabled: true, child: child),
      builder: (context, inner) {
        final t = KinetiqMotion.curve.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(_direction * 14.0 * (1.0 - t), 0),
            child: inner,
          ),
        );
      },
    );
  }
}

/// Minimalist 5-tab navigation bar with hairline border, smooth sliding dot
/// indicator, animated icon transitions, and a raised solid Camera button.
class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  void _selectBranch(int branchIndex) {
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currentIndex = navigationShell.currentIndex;
    const centerSpacerWidth = 72.0;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: SizedBox(
          height: 80,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                height: 64,
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: colorScheme.outline, width: 1),
                  ),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final tabWidth =
                        (constraints.maxWidth - centerSpacerWidth) / 4;
                    final dotCenterX = switch (currentIndex) {
                      0 => tabWidth * 0.5,
                      1 => tabWidth * 1.5,
                      2 => tabWidth * 2.5 + centerSpacerWidth,
                      _ => tabWidth * 3.5 + centerSpacerWidth,
                    };

                    return Stack(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _NavTabItem(
                                icon: Icons.home_outlined,
                                selectedIcon: Icons.home_rounded,
                                label: 'Home',
                                selected: currentIndex == 0,
                                onTap: () => _selectBranch(0),
                              ),
                            ),
                            Expanded(
                              child: _NavTabItem(
                                icon: Icons.fitness_center_outlined,
                                selectedIcon: Icons.fitness_center_rounded,
                                label: 'Workouts',
                                selected: currentIndex == 1,
                                onTap: () => _selectBranch(1),
                              ),
                            ),
                            const SizedBox(width: centerSpacerWidth),
                            Expanded(
                              child: _NavTabItem(
                                icon: Icons.bar_chart_outlined,
                                selectedIcon: Icons.bar_chart_rounded,
                                label: 'Progress',
                                selected: currentIndex == 2,
                                onTap: () => _selectBranch(2),
                              ),
                            ),
                            Expanded(
                              child: _NavTabItem(
                                icon: Icons.person_outline,
                                selectedIcon: Icons.person_rounded,
                                label: 'Profile',
                                selected: currentIndex == 3,
                                onTap: () => _selectBranch(3),
                              ),
                            ),
                          ],
                        ),
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 300),
                          curve: KinetiqMotion.curve,
                          left: dotCenterX - 2,
                          bottom: 10,
                          child: IgnorePointer(
                            child: Container(
                              key: const ValueKey('nav-sliding-dot'),
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: colorScheme.onSurface,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Positioned(
                top: 0,
                child: _RaisedCameraButton(
                  onTap: () => context.pushNamed(AppRoutes.poseName),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = selected
        ? colorScheme.onSurface
        : colorScheme.onSurfaceVariant;

    return Semantics(
      label: label,
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 18),
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: KinetiqMotion.curve,
              switchOutCurve: KinetiqMotion.reverseCurve,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(
                    begin: 0.9,
                    end: 1.0,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: Icon(
                selected ? selectedIcon : icon,
                key: ValueKey('$label-$selected'),
                size: 24,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RaisedCameraButton extends StatelessWidget {
  const _RaisedCameraButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: 'Camera',
      child: PressScale(
        pressedScale: 0.95,
        child: Container(
          width: 62,
          height: 62,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            shape: BoxShape.circle,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colorScheme.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: const ValueKey('nav-camera-button'),
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: Center(
                  child: Icon(
                    Icons.videocam_rounded,
                    color: colorScheme.onPrimary,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
