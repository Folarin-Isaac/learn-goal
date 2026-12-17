import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lengoal/app/app.dart';
import 'package:lengoal/core/di/injector.dart';
import 'package:lengoal/features/auth/presentation/pages/login_page.dart';

import '../../helpers/helpers.dart';

void main() {
  group('App', () {
    // App() reads AuthRepository via getIt (through AuthBloc and
    // AppRouter), so DI has to be set up before pumping it, same as
    // bootstrap.dart does at real app startup. ApiClient inside DI reads
    // Env.baseUrl, so the test settings have to be loaded first too.
    setUp(() async {
      // Startup checks the connection and reads the saved session from
      // secure storage. Tests have no device, so answer as "online" with
      // nothing saved (a signed-out user).
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (call) async => ['wifi'],
        )
        ..setMockMethodCallHandler(
          const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
          (call) async => call.method == 'readAll' ? <String, String>{} : null,
        );
      loadTestEnv();
      await setupInjector();
    });
    tearDown(getIt.reset);

    testWidgets('renders LoginPage when unauthenticated', (tester) async {
      await tester.pumpWidget(const App());
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });
}
