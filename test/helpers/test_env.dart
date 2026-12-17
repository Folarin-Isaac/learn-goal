import 'package:flutter_dotenv/flutter_dotenv.dart';

// Tests run without a flavor, so no .env file is bundled for them (each
// build only gets its own flavor's file). Load fixed, fake settings instead
// so tests never depend on, or reach, a real server.
void loadTestEnv() {
  dotenv.testLoad(
    fileInput: '''
BASE_URL=https://api.example.test
LIVEKIT_URL=wss://livekit.example.test
''',
  );
}
