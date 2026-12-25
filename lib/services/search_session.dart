import 'package:flutter/foundation.dart';
import 'package:delta_sound/models/track.dart';
import 'package:delta_sound/services/multi_source_service.dart';

/// Observable Search state, shared between the Like/Hero and Search tabs.
///
/// Wraps the [MultiSourceService] so the whole app searches through one
/// stateful source of truth: tracks, loading, error.
class SearchSession extends ChangeNotifier {
  SearchSession({required MultiSourceService sources})
      : _sources = sources;

  final MultiSourceService _sources;

  List<Track> tracks = const <Track>[];
  bool loading = false;
  String? error;
  String lastQuery = '';

  /// The single friendly line shown when the source cannot be reached.
  /// Raw socket/TLS/API errors are never shown to the user.
  static const String friendlyErrorMessage =
      'Не удалось подключиться к источнику. Попробуйте другой запрос или проверьте сеть';

  /// The friendly line shown when a source is not available in this build.
  static const String unavailableMessage =
      'Этот источник пока недоступен в этой сборке — выберите SoundCloud';

  /// Starts a new search for [query]. Throws nothing — all failures are
  /// represented as [error] + empty [tracks].
  Future<void> run(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    loading = true;
    error = null;
    lastQuery = q;
    tracks = const <Track>[];
    notifyListeners();

    try {
      tracks = await _sources.search(q);
    } on SourceAvailabilityException catch (_) {
      error = unavailableMessage;
    } catch (_) {
      error = friendlyErrorMessage;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
