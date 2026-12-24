/// A single track returned by a music source (SoundCloud or YouTube).
class Track {
  /// Stable id from the source (SoundCloud id as digits, or YouTube videoId).
  final String id;
  final String title;
  final String artist;
  final String? artworkUrl;
  final int durationMs;
  final String? permalinkUrl;

  /// Where the track came from: 'soundcloud' (default) or 'youtube'.
  final String source;

  const Track({
    required this.id,
    required this.title,
    required this.artist,
    this.artworkUrl,
    required this.durationMs,
    this.permalinkUrl,
    this.source = 'soundcloud',
  });

  bool get isYouTube => source == 'youtube';

  /// Builds a [Track] from a SoundCloud `/tracks` search result item.
  factory Track.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final rawTitle = (json['title'] as String?)?.trim();
    final rawArtist = (user?['username'] as String?)?.trim();

    return Track(
      id: json['id'].toString(),
      title: (rawTitle != null && rawTitle.isNotEmpty) ? rawTitle : 'Unknown track',
      artist: (rawArtist != null && rawArtist.isNotEmpty) ? rawArtist : 'Unknown artist',
      artworkUrl: json['artwork_url'] as String?,
      durationMs: (json['duration'] as num?)?.round() ?? 0,
      permalinkUrl: json['permalink_url'] as String?,
      source: 'soundcloud',
    );
  }

  /// Builds a YouTube track from a parsed InnerTube video object.
  ///
  /// [id] is the YouTube videoId.
  factory Track.youtube({
    required String id,
    required String title,
    required String artist,
    String? artworkUrl,
    required int durationMs,
  }) {
    return Track(
      id: id,
      title: title,
      artist: artist,
      artworkUrl: artworkUrl,
      durationMs: durationMs,
      permalinkUrl: 'https://www.youtube.com/watch?v=$id',
      source: 'youtube',
    );
  }

  /// A larger cover image. SoundCloud returns `-large` by default; we
  /// upgrade it to the 500x500 variant for crisp artwork.
  String get displayArtwork {
    final a = artworkUrl;
    if (a == null || a.isEmpty) return '';
    return a
        .replaceAll('-large.', '-t500x500.')
        .replaceAll('-crop.', '-t500x500.')
        .replaceAll('-t50x50.', '-t500x500.');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Track && other.id == id && other.source == source;

  @override
  int get hashCode => Object.hash(id, source);
}
