import 'package:lengoal/core/core.dart';

class ChatThreadHeader extends StatelessWidget {
  const new({required this.title, required this.onOpenClass, super.key});

  final String title;
  final VoidCallback onOpenClass;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        children: [
          const AppBackButton(),
          const Gap(AppSpacing.s8),
          Expanded(
            child: Semantics(
              button: true,
              label: context.l10n.chatsViewClass,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppSpacing.r8),
                onTap: onOpenClass,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s4,
                    vertical: AppSpacing.s4,
                  ),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.titleLarge,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.l10n.chatsViewClass,
            onPressed: onOpenClass,
            icon: Icon(
              Icons.info_outline_rounded,
              color: context.colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
