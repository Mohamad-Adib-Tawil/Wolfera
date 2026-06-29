import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:wolfera/common/models/page_state/bloc_status.dart';
import 'package:wolfera/features/auth/presentation/bloc/auth_bloc.dart';

import '../../helpers/mocks.dart';
import '../../helpers/pump_app.dart';

// ──────────────────────────────────────────
// Minimal fake AuthBloc for widget tests
// ──────────────────────────────────────────
class FakeAuthBloc extends Fake implements AuthBloc {
  @override
  AuthState state = AuthState();

  @override
  Stream<AuthState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}

  @override
  void add(AuthEvent event) {}

  @override
  bool get isClosed => false;
}

// ──────────────────────────────────────────
// A simple widget that renders a subset of
// login page content (avoids GoRouter / GetIt
// complications in widget tests).
// ──────────────────────────────────────────
class _LoginTestWidget extends StatelessWidget {
  const _LoginTestWidget({required this.authBloc});
  final AuthBloc authBloc;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          return Column(
            children: [
              if (state.loginStatus.isLoading())
                const CircularProgressIndicator(key: Key('loading_indicator')),
              if (state.loginStatus.isFail())
                Text(
                  state.loginStatus.error ?? 'Error',
                  key: const Key('error_text'),
                ),
              ElevatedButton(
                key: const Key('login_button'),
                onPressed: () {},
                child: const Text('Login'),
              ),
            ],
          );
        },
      ),
    );
  }
}

void main() {
  setUp(() => registerFallbackValues());

  group('Auth — login state rendering', () {
    testWidgets('shows login button in initial state', (tester) async {
      final bloc = FakeAuthBloc();

      await pumpWidget(tester, _LoginTestWidget(authBloc: bloc));

      expect(find.byKey(const Key('login_button')), findsOneWidget);
      expect(find.byKey(const Key('loading_indicator')), findsNothing);
    });

    testWidgets('shows loading indicator when loginStatus is loading', (
      tester,
    ) async {
      final bloc = FakeAuthBloc()
        ..state = AuthState(loginStatus: const BlocStatus.loading());

      await pumpWidget(tester, _LoginTestWidget(authBloc: bloc));

      expect(find.byKey(const Key('loading_indicator')), findsOneWidget);
    });

    testWidgets('shows error text when loginStatus is fail', (tester) async {
      final bloc = FakeAuthBloc()
        ..state = AuthState(
          loginStatus: const BlocStatus.fail(error: 'Invalid credentials'),
        );

      await pumpWidget(tester, _LoginTestWidget(authBloc: bloc));

      expect(find.byKey(const Key('error_text')), findsOneWidget);
      expect(find.text('Invalid credentials'), findsOneWidget);
    });

    testWidgets('does not show error in success state', (tester) async {
      final bloc = FakeAuthBloc()
        ..state = AuthState(loginStatus: const BlocStatus.success());

      await pumpWidget(tester, _LoginTestWidget(authBloc: bloc));

      expect(find.byKey(const Key('error_text')), findsNothing);
    });
  });
}
