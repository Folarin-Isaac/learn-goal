import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:lengoal/core/core.dart';
import 'package:lengoal/features/classes/presentation/models/classes_hub_tab.dart';
import 'package:lengoal/features/dashboard/presentation/widgets/goal_switcher_button.dart';

class DashboardTopBar extends StatelessWidget {
  const new({required this.firstName, super.key, this.avatarUrl});

  final String? firstName;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: GoalSwitcherButton(),
          ),
        ),
        const Gap(AppSpacing.s8),
        IconButton(
          onPressed: () async {
            AppHaptics.selection();
            await context.pushNamed(RouteNames.calendar);
          },
          icon: Assets.icons.calendarIcon.svg(
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(
              context.colors.onSurface,
              BlendMode.srcIn,
            ),
          ),
        ),
        IconButton(
          onPressed: () {
            AppHaptics.selection();
            ClassesHubTabRequest.pending.value = ClassesHubTab.saved;
            context.goNamed(RouteNames.classesHub);
          },
          icon: Assets.icons.heartIcon.svg(
            width: 24,
            height: 24,
            colorFilter: ColorFilter.mode(
              context.colors.onSurface,
              BlendMode.srcIn,
            ),
          ),
        ),
        const Gap(AppSpacing.s8),
        _Avatar(firstName: firstName, avatarUrl: avatarUrl),
      ],
    );
  }
}

class _Avatar extends StatefulWidget {
  const new({required this.firstName, this.avatarUrl});

  final String? firstName;
  final String? avatarUrl;

  @override
  State<_Avatar> createState() => _AvatarState();
}

class _AvatarState extends State<_Avatar> {
  bool _imageFailed = false;

  @override
  void didUpdateWidget(covariant _Avatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.avatarUrl != widget.avatarUrl) {
      _imageFailed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final initial = (widget.firstName == null || widget.firstName!.isEmpty)
        ? ''
        : widget.firstName![0].toUpperCase();
    final hasAvatar =
        !_imageFailed &&
        widget.avatarUrl != null &&
        widget.avatarUrl!.isNotEmpty;

    return GestureDetector(
      onTap: () {
        AppHaptics.selection();
        unawaited(context.pushNamed(RouteNames.profile));
      },
      child: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.brandPrimary,
        foregroundColor: Colors.white,
        backgroundImage: hasAvatar
            ? CachedNetworkImageProvider(widget.avatarUrl!)
            : null,
        onBackgroundImageError: hasAvatar
            ? (error, stackTrace) {
                if (mounted) setState(() => _imageFailed = true);
              }
            : null,
        child: hasAvatar
            ? null
            : Text(
                initial,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
      ),
    );
  }
}
