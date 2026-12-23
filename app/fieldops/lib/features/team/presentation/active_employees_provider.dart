import 'package:fieldops/features/auth/domain/user.dart';
import 'package:fieldops/features/team/data/team_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The employees a manager can assign work to.
final activeEmployeesProvider = FutureProvider.autoDispose<List<User>>(
  (ref) => ref.watch(teamRepositoryProvider).getActiveEmployees(),
);
