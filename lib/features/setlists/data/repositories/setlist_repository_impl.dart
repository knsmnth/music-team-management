import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/setlist.dart';
import '../datasources/supabase_setlist_data_source.dart';

abstract class SetlistRepository {
  Future<List<Setlist>> getAllSetlists();
  Future<Setlist?> getSetlistById(String id);
  Future<Setlist?> getSetlistByEventId(String eventId);
  Future<Setlist> saveSetlist(Setlist setlist);
  Future<void> deleteSetlist(String id);
  Future<void> recordSetlistView(String setlistId, SetlistViewer viewer);
}

class SetlistRepositoryImpl implements SetlistRepository {
  final SupabaseSetlistDataSource supabaseDataSource;

  SetlistRepositoryImpl({required this.supabaseDataSource});

  @override
  Future<List<Setlist>> getAllSetlists() async {
    return await supabaseDataSource.getSetlists();
  }

  @override
  Future<Setlist?> getSetlistById(String id) async {
    return await supabaseDataSource.getSetlistById(id);
  }

  @override
  Future<Setlist?> getSetlistByEventId(String eventId) async {
    return await supabaseDataSource.getSetlistByEventId(eventId);
  }

  @override
  Future<Setlist> saveSetlist(Setlist setlist) async {
    return await supabaseDataSource.saveSetlist(setlist);
  }

  @override
  Future<void> deleteSetlist(String id) async {
    await supabaseDataSource.deleteSetlist(id);
  }

  @override
  Future<void> recordSetlistView(String setlistId, SetlistViewer viewer) async {
    await supabaseDataSource.recordSetlistView(setlistId, viewer);
  }
}

final setlistRepositoryProvider = Provider<SetlistRepository>((ref) {
  final supabaseDataSource = ref.watch(supabaseSetlistDataSourceProvider);
  return SetlistRepositoryImpl(supabaseDataSource: supabaseDataSource);
});

final setlistsRefreshTriggerProvider = StateProvider<int>((ref) => 0);

final allSetlistsProvider = FutureProvider<List<Setlist>>((ref) async {
  ref.watch(setlistsRefreshTriggerProvider);
  final repo = ref.watch(setlistRepositoryProvider);
  return await repo.getAllSetlists();
});

final setlistByIdProvider = FutureProvider.family<Setlist?, String>((ref, id) async {
  ref.watch(setlistsRefreshTriggerProvider);
  final repo = ref.watch(setlistRepositoryProvider);
  final direct = await repo.getSetlistById(id);
  if (direct != null) return direct;
  return await repo.getSetlistByEventId(id);
});

final setlistByEventIdProvider = FutureProvider.family<Setlist?, String>((ref, eventId) async {
  ref.watch(setlistsRefreshTriggerProvider);
  final repo = ref.watch(setlistRepositoryProvider);
  return await repo.getSetlistByEventId(eventId);
});
