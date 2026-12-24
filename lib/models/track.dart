/// A single track returned by SoundCloud.
class Track {
  /// Stable id from the source (SoundCloud numeric id as a digit string).
  final String id;
  final String title;
  final String artist;
  final String? artworkUrl;
  final int durationMs;
  final String? permalinkUrl;

  const Track({
    required this.id,
    required this.title,
    required this.artist,
    this.artworkUrl,
    required this.durationMs,
    this.permalinkUrl,
  });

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
      identical(this, other) || other is Track && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
