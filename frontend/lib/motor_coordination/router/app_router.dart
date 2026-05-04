import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frontend/motor_coordination/features/start/start_screen.dart';
import 'package:frontend/motor_coordination/features/gameplay/gameplay_screen.dart';

part 'app_router.g.dart';

@riverpod
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        name: 'start',
        builder: (context, state) => const StartScreen(),
      ),
      GoRoute(
        path: '/gameplay',
        name: 'gameplay',
        builder: (context, state) => const GameplayScreen(),
      ),
    ],
  );
}
