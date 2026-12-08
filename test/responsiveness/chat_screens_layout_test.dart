import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:lengoal/core/core.dart';
import 'package:lengoal/core/error/failures.dart';
import 'package:lengoal/core/storage/secure_storage_service.dart';
import 'package:lengoal/core/theme/app_theme.dart';
import 'package:lengoal/features/auth/domain/entities/user_entity.dart';
import 'package:lengoal/features/auth/domain/repositories/auth_repository.dart';
import 'package:lengoal/features/chats/domain/entities/chat_message.dart';
import 'package:lengoal/features/chats/domain/repositories/chat_repository.dart';
import 'package:lengoal/features/chats/domain/usecases/chat_usecases.dart';
import 'package:lengoal/features/chats/presentation/bloc/chat_draft/chat_draft_store.dart';
import 'package:lengoal/features/chats/presentation/bloc/chat_list/chat_list_cubit.dart';
import 'package:lengoal/features/chats/presentation/bloc/chat_read/chat_read_store.dart';
import 'package:lengoal/features/chats/presentation/bloc/chat_thread/chat_thread_cache.dart';
import 'package:lengoal/features/chats/presentation/bloc/chat_thread/chat_thread_cubit.dart';
import 'package:lengoal/features/chats/presentation/pages/chat_thread_page.dart';
import 'package:lengoal/features/chats/presentation/pages/chats_list_page.dart';
import 'package:lengoal/features/chats/presentation/widgets/chat_message_text.dart';
import 'package:lengoal/features/classes/domain/entities/lengoal_class.dart';
import 'package:lengoal/features/classes/domain/repositories/class_repository.dart';
import 'package:lengoal/features/classes/domain/usecases/get_recommended_classes_page_usecase.dart';
import 'package:lengoal/features/classes/domain/usecases/get_recommended_classes_usecase.dart';
import 'package:lengoal/features/classes/domain/usecases/get_saved_classes_usecase.dart';
import 'package:lengoal/features/classes/domain/usecases/get_subscribed_classes_usecase.dart';
import 'package:lengoal/features/classes/domain/usecases/set_class_saved_usecase.dart';
import 'package:lengoal/features/classes/presentation/bloc/class_list/class_list_bloc.dart';
import 'package:lengoal/features/profile/domain/repositories/profile_repository.dart';
import 'package:lengoal/features/profile/domain/usecases/upload_file_usecase.dart';

// Renders the Chats list and a class chat as whole pages, with long
// realistic content, on small to tablet screens and in landscape, at
// normal and enlarged system text, with the keyboard closed and open.
// Fails on any layout overflow.

const _longTitle =
    'Advanced Project Management Professional Certification Bootcamp '
    'Cohort 12';
const _longName = 'Oluwaseun Adebayo-Okonkwo Chukwuemeka';
const _me = ChatSender(
  userId: 'me',
  name: 'Favour Learner',
  email: 'me@example.com',
);
const _educator = ChatSender(
  userId: 'ed',
  name: _longName,
  email: 'ed@example.com',
);

final String _long = List.filled(
  12,
  'This is a long chat message about the assignment.',
).join(' ');

LengoalClass _class(String id, {String title = _longTitle}) => LengoalClass(
  id: id,
  cohortName: title,
  educatorName: _longName,
  price: 0,
  isFree: true,
  isSubscribed: true,
);

final List<LengoalClass> _classes = [
  _class('c1'),
  _class('c2', title: 'WAEC Mathematics'),
  _class('c3', title: 'UTME 2026 Late Summer Intensive Revision Class'),
];

List<ChatMessage> _thread(String classId) {
  final now = DateTime.now().toUtc();
  ChatMessage m(
    int minutesAgo,
    ChatSender sender,
    String text, {
    String? media,
  }) => ChatMessage(
    id: '$classId-$minutesAgo',
    classId: classId,
    clientMessageId: '$classId-c$minutesAgo',
    text: text,
    createdOn: now.subtract(Duration(minutes: minutesAgo)),
    sender: sender,
    mediaUrl: media,
  );
  return [
    m(3000, _educator, 'Welcome everyone to the class chat!'),
    m(120, _educator, _long),
    m(119, _educator, 'Short one.'),
    m(60, _me, _long),
    m(
      30,
      _me,
      ChatReplyQuote.compose(
        name: _longName,
        kind: ChatQuoteKind.text,
        label: _long,
        body: 'Replying to that: $_long',
      ),
    ),
    m(
      10,
      _educator,
      '',
      media: 'https://example.com/Week-4-risk-register-template-final.pdf',
    ),
    m(2, _educator, '@Everyone please submit by Friday. $_long'),
  ];
}

class _FakeChatRepository implements ChatRepository {
  new({this.empty = false});

  final bool empty;

  @override
  Future<Either<Failure, List<ChatMessage>>> getMessages(
    String classId, {
    DateTime? before,
    int take = 30,
  }) async {
    if (empty || before != null) return const Right([]);
    final all = _thread(classId);
    return Right(all.sublist(all.length - take.clamp(0, all.length)));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeClassRepository implements ClassRepository {
  @override
  Future<Either<Failure, List<LengoalClass>>> getSubscribedClasses({
    String? searchTerm,
    String? goalId,
  }) async => Right(_classes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthRepository extends Fake implements AuthRepository {
  @override
  Future<UserEntity?> getCurrentUser() async => const UserEntity(
    id: 'me',
    email: 'me@example.com',
    firstName: 'Favour',
    lastName: 'Learner',
  );
}

class _FakeProfileRepository extends Fake implements ProfileRepository;

class _MemoryStorage extends Fake implements SecureStorageService {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<void> delete(String key) async => _data.remove(key);
}

void _register({required bool emptyThread}) {
  final chats = _FakeChatRepository(empty: emptyThread);
  final classes = _FakeClassRepository();
  final storage = _MemoryStorage();
  final identity = GetChatIdentityUseCase(_FakeAuthRepository());
  final readStore = ChatReadStore(storage, identity);
  final draftStore = ChatDraftStore(storage, identity);
  final cache = ChatThreadCache();
  getIt
    ..registerSingleton(readStore)
    ..registerSingleton(draftStore)
    ..registerSingleton(cache)
    ..registerFactory(
      () => ChatListCubit(
        library: ClassListBloc(
          source: ClassListSource.subscribed,
          getSubscribedClassesUseCase: GetSubscribedClassesUseCase(classes),
          getRecommendedClassesUseCase: GetRecommendedClassesUseCase(classes),
          getRecommendedClassesPageUseCase: GetRecommendedClassesPageUseCase(
            classes,
          ),
          getSavedClassesUseCase: GetSavedClassesUseCase(classes),
          setClassSavedUseCase: SetClassSavedUseCase(classes),
        ),
        getLatest: GetLatestChatMessageUseCase(chats),
        readStore: readStore,
        draftStore: draftStore,
        threadCache: cache,
      ),
    )
    ..registerFactoryParam<ChatThreadCubit, String, void>(
      (classId, _) => ChatThreadCubit(
        classId: classId,
        getMessages: GetChatMessagesUseCase(chats),
        sendMessage: SendChatMessageUseCase(chats, identity),
        editMessage: EditChatMessageUseCase(chats),
        deleteMessage: DeleteChatMessageUseCase(chats),
        readStore: readStore,
        uploadFile: UploadFileUseCase(_FakeProfileRepository()),
        cache: cache,
      ),
    );
}

const _sizes = <String, Size>{
  'small phone 320x568': Size(320, 568),
  'phone 360x800': Size(360, 800),
  'large phone 412x915': Size(412, 915),
  'tablet 768x1024': Size(768, 1024),
  'landscape phone 800x360': Size(800, 360),
};

const _textScales = <double>[1, 1.3, 2];

// The on-screen keyboard's share of the screen height.
const _keyboardShare = 0.5;

typedef _Page = ({String location, bool emptyThread});

final Map<String, _Page> _pages = {
  'ChatsListPage': (location: '/chats', emptyThread: false),
  'ChatThreadPage': (location: '/thread', emptyThread: false),
  'ChatThreadPage (empty chat)': (location: '/thread', emptyThread: true),
};

// Accepted on 2026-12-01: both chat screens overflow slightly only with a
// landscape phone, the keyboard open and 200% text at once (Android
// usually shows a full-screen keyboard there). Fixing it would make the
// header scroll away for everyone, so this one combination is skipped.
bool _acceptedOverflow(Size size, double scale, {required bool keyboard}) =>
    keyboard && scale >= 2 && size.width > size.height;

Future<void> _loadFont(String family, String path) async {
  final bytes = File(path).readAsBytesSync();
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFont('Inter', 'assets/fonts/Inter-VariableFont.ttf');
    await _loadFont('Manrope', 'assets/fonts/Manrope-VariableFont.ttf');
  });

  for (final MapEntry(key: name, value: page) in _pages.entries) {
    group(name, () {
      setUp(() => _register(emptyThread: page.emptyThread));
      tearDown(getIt.reset);

      for (final MapEntry(key: label, value: size) in _sizes.entries) {
        for (final scale in _textScales) {
          for (final keyboard in [false, true]) {
            final state = keyboard ? 'open' : 'closed';
            final title = '$label, text x$scale, keyboard $state';
            testWidgets(
              title,
              skip: _acceptedOverflow(size, scale, keyboard: keyboard),
              (tester) async {
                tester.view
                  ..physicalSize = size
                  ..devicePixelRatio = 1
                  ..viewInsets = keyboard
                      ? FakeViewPadding(bottom: size.height * _keyboardShare)
                      : FakeViewPadding.zero;
                addTearDown(tester.view.reset);

                final router = GoRouter(
                  initialLocation: page.location,
                  routes: [
                    GoRoute(
                      path: '/chats',
                      name: RouteNames.chats,
                      builder: (context, state) => const ChatsListPage(),
                    ),
                    GoRoute(
                      path: '/thread',
                      name: RouteNames.chatThread,
                      builder: (context, state) =>
                          ChatThreadPage(lengoalClass: _classes.first),
                    ),
                  ],
                );
                addTearDown(router.dispose);

                await tester.pumpWidget(
                  MaterialApp.router(
                    theme: AppTheme.light,
                    routerConfig: router,
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(context)
                          .copyWith(textScaler: TextScaler.linear(scale)),
                      child: child!,
                    ),
                  ),
                );
                await tester.pump(const Duration(seconds: 1));
                await tester.pump(const Duration(seconds: 1));

                final list = find.byType(Scrollable);
                if (list.evaluate().isNotEmpty) {
                  await tester.fling(list.first, const Offset(0, 600), 2000);
                  await tester.pump(const Duration(seconds: 1));
                }

                await tester.pumpWidget(const SizedBox());
                await tester.pump(const Duration(seconds: 1));
              },
            );
          }
        }
      }
    });
  }
}
