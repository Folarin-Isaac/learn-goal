import 'package:lengoal/core/core.dart';

class CommunityComposer extends StatelessWidget {
  const new({
    required this.controller,
    required this.hint,
    required this.onSubmit,
    super.key,
    this.avatarInitial,
    this.avatarColor,
    this.isLoading = false,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSubmit;
  final String? avatarInitial;
  final Color? avatarColor;
  final bool isLoading;

  static const int _maxVisibleLines = 5;
  static const double _fieldRadius = 24;

  static OutlineInputBorder _border([BorderSide side = BorderSide.none]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(_fieldRadius),
        borderSide: side,
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (avatarInitial != null) ...[
          CircleAvatar(
            radius: 18,
            backgroundColor: avatarColor,
            foregroundColor: Colors.white,
            child: Text(
              avatarInitial!,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const Gap(AppSpacing.s8),
        ],
        Expanded(
          child: TextField(
            autofillHints: null,
            controller: controller,
            minLines: 1,
            maxLines: _maxVisibleLines,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: hint,
              filled: true,
              fillColor: context.colors.surfaceContainerHighest,
              border: _border(),
              enabledBorder: _border(),
              focusedBorder: _border(
                BorderSide(color: context.colors.primary, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s16,
                vertical: AppSpacing.s16,
              ),
            ),
          ),
        ),
        const Gap(AppSpacing.s8),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            final enabled = value.text.trim().isNotEmpty;
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.s24,
                  vertical: AppSpacing.s16,
                ),
              ),
              onPressed: isLoading ? () {} : (enabled ? onSubmit : null),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: isLoading ? 0 : 1,
                    child: Text(context.l10n.communityPostButton),
                  ),
                  if (isLoading)
                    SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.colors.onPrimary,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
