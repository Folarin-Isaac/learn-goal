import 'dart:async';

import 'package:lengoal/core/core.dart';
import 'package:lengoal/features/goal_setup/presentation/bloc/active_goal/active_goal_cubit.dart';

class GoalSwitcherButton extends StatefulWidget {
  const new({super.key});

  @override
  State<GoalSwitcherButton> createState() => _GoalSwitcherButtonState();
}

class _GoalSwitcherButtonState extends State<GoalSwitcherButton> {
  static const double _swipeDistance = 12;
  static const double _swipeVelocity = 200;

  double _dragDy = 0;
  int _direction = 0;

  void _onDragEnd(
    DragEndDetails details,
    ActiveGoalCubit cubit,
    ActiveGoalState state,
  ) {
    final dy = _dragDy;
    _dragDy = 0;
    final velocity = details.primaryVelocity ?? 0;
    final int step;
    if (dy.abs() >= _swipeDistance) {
      step = dy < 0 ? 1 : -1;
    } else if (velocity.abs() >= _swipeVelocity) {
      step = velocity < 0 ? 1 : -1;
    } else {
      return;
    }
    final active = state.activeGoal;
    final goals = state.goals;
    if (active == null || goals.length < 2) return;
    final index = goals.indexWhere((g) => g.id == active.id);
    final next = goals[(index + step) % goals.length];
    setState(() => _direction = step);
    AppHaptics.selection();
    unawaited(cubit.select(next));
  }

  Widget _animatedLabel(BuildContext context, String label, Object id) {
    final currentKey = ValueKey(id);
    return ClipRect(
      child: AnimatedSize(
        duration: AppMotion.base,
        curve: AppMotion.standard,
        alignment: AlignmentDirectional.centerStart,
        child: AnimatedSwitcher(
          duration: AppMotion.base,
          switchInCurve: AppMotion.enter,
          switchOutCurve: AppMotion.exit,
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [...previous, ?current],
          ),
          transitionBuilder: (child, animation) {
            final shift = _direction.toDouble();
            final begin = Offset(0, child.key == currentKey ? shift : -shift);
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(
                  begin: begin,
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: Text(
            label,
            key: currentKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = getIt<ActiveGoalCubit>();
    return BlocBuilder<ActiveGoalCubit, ActiveGoalState>(
      bloc: cubit,
      builder: (context, state) {
        final active = state.activeGoal;
        final isLoading =
            active == null &&
            (state.status == ActiveGoalStatus.initial ||
                state.status == ActiveGoalStatus.loading);
        final label =
            active?.goalName ??
            (state.status == ActiveGoalStatus.failure
                ? context.l10n.dashboardGoalsRetry
                : context.l10n.dashboardSetGoal);
        final canSwipe = active != null && state.goals.length > 1;

        return Builder(
          builder: (buttonContext) => GestureDetector(
            onVerticalDragStart: canSwipe ? (_) => _dragDy = 0 : null,
            onVerticalDragUpdate: canSwipe
                ? (details) => _dragDy += details.delta.dy
                : null,
            onVerticalDragEnd: canSwipe
                ? (details) => _onDragEnd(details, cubit, state)
                : null,
            onTap: isLoading
                ? null
                : () {
                    if (active != null) {
                      unawaited(_openMenu(buttonContext, cubit, state));
                    } else if (state.status == ActiveGoalStatus.failure) {
                      AppHaptics.selection();
                      unawaited(cubit.load());
                    } else {
                      unawaited(_createGoal(buttonContext, cubit));
                    }
                  },
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s8,
              ),
              decoration: BoxDecoration(
                color: buttonContext.colors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
              child: isLoading
                  ? const Shimmer(child: SkeletonBox(width: 96))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: _animatedLabel(
                            buttonContext,
                            label,
                            active?.id ?? label,
                          ),
                        ),
                        const Gap(AppSpacing.s4),
                        Icon(
                          active != null
                              ? Icons.keyboard_arrow_down
                              : state.status == ActiveGoalStatus.failure
                              ? Icons.refresh
                              : Icons.add,
                          size: 18,
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _createGoal(BuildContext context, ActiveGoalCubit cubit) async {
    AppHaptics.selection();
    await context.pushNamed(RouteNames.goalCategory);
    await cubit.load();
  }

  Future<void> _openMenu(
    BuildContext context,
    ActiveGoalCubit cubit,
    ActiveGoalState state,
  ) async {
    AppHaptics.selection();
    final renderBox = context.findRenderObject()! as RenderBox;
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final topLeft = renderBox.localToGlobal(
      Offset(0, renderBox.size.height + 8),
      ancestor: overlay,
    );
    final bottomRight = renderBox.localToGlobal(
      renderBox.size.bottomRight(const Offset(0, 8)),
      ancestor: overlay,
    );
    final position = RelativeRect.fromRect(
      Rect.fromPoints(topLeft, bottomRight),
      Offset.zero & overlay.size,
    );

    const createNewGoal = '__create_new_goal__';
    final activeId = state.activeGoal?.id;
    final selected = await showMenu<String>(
      context: context,
      position: position,
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.r16),
      ),
      constraints: const BoxConstraints(minWidth: 220),
      items: [
        for (final goal in state.goals)
          PopupMenuItem(
            value: goal.id,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    goal.goalName,
                    style: context.textTheme.bodyLarge,
                  ),
                ),
                if (goal.id == activeId)
                  Icon(Icons.check, size: 18, color: context.colors.primary),
              ],
            ),
          ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem(
          value: createNewGoal,
          child: Row(
            children: [
              Icon(Icons.add, size: 18, color: context.colors.primary),
              const Gap(AppSpacing.s8),
              Text(
                context.l10n.dashboardCreateNewGoal,
                style: context.textTheme.bodyLarge?.copyWith(
                  color: context.colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (selected == null || !context.mounted) return;
    if (selected == createNewGoal) {
      await _createGoal(context, cubit);
      return;
    }
    final goal = state.goals.where((g) => g.id == selected).firstOrNull;
    if (goal != null) {
      if (mounted) setState(() => _direction = 0);
      AppHaptics.selection();
      await cubit.select(goal);
    }
  }
}
