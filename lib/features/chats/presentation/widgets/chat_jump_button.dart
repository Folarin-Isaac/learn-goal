import 'package:lengoal/core/core.dart';

class ChatJumpButton extends StatelessWidget {
  const new({required this.onTap, this.label, super.key});

  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final text = label;
    return Material(
      color: AppColors.brandPrimary,
      elevation: 3,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Tooltip(
          message: context.l10n.chatsJumpToLatest,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: text == null ? AppSpacing.s8 : AppSpacing.s16,
              vertical: AppSpacing.s8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (text != null) ...[
                  Text(
                    text,
                    style: context.textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const Gap(AppSpacing.s4),
                ],
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
