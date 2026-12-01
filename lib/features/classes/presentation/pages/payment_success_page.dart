import 'package:lengoal/core/core.dart';
import 'package:lengoal/features/classes/presentation/models/class_detail.dart';

class PaymentSuccessPage extends StatelessWidget {
  const new({required this.detail, this.onProceed, super.key});

  final ClassDetail detail;
  final VoidCallback? onProceed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FillScrollView(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SuccessPop(
                child: Assets.icons.successCheckIcon.svg(width: 96, height: 96),
              ),
              const Gap(AppSpacing.s24),
              WholeWordText(
                context.l10n.paymentReceivedTitle,
                textAlign: TextAlign.center,
                style: context.textTheme.headlineMedium,
              ),
              const Gap(AppSpacing.s4),
              Text(
                context.l10n.paymentReceivedBody,
                textAlign: TextAlign.center,
                style: context.textTheme.bodyMedium,
              ),
              const Gap(AppSpacing.s32),
              AppButton(
                label: context.l10n.paymentProceedButton,
                onPressed: () {
                  AppHaptics.selection();
                  final proceed = onProceed;
                  if (proceed != null) {
                    proceed();
                    return;
                  }
                  context.pushReplacementNamed(
                    RouteNames.classDetails,
                    extra: detail.source,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
