import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';
import '../data/models.dart';
import '../data/repositories.dart';

/// База открывается в main() и передаётся сюда через overrideWithValue.
final appDatabaseProvider = Provider<AppDatabase>(
  (ref) => throw StateError('База данных не открыта'),
);

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(appDatabaseProvider).db),
);

final messageRepositoryProvider = Provider<MessageRepository>(
  (ref) => MessageRepository(ref.watch(appDatabaseProvider).db),
);

final currentProfileProvider = FutureProvider<LocalProfile?>(
  (ref) => ref.watch(profileRepositoryProvider).currentProfile(),
);
