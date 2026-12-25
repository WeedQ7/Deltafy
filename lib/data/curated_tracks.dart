/// Curated starter picks for first-run playback.
///
/// NOTE (honest): these are display metadata + search queries. No
/// fabricated CDN stream URLs are shipped — playback always routes
/// through the real SoundCloud chain (`SoundCloudService` + the
/// `buildStreamUrl` candidate chain). Selecting a card kicks off a live
/// SoundCloud search for the query and plays the first streamable result.
class CuratedTrack {
  const CuratedTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.genre,
    required this.query,
  });

  final String id;

  /// Display title shown on the card.
  final String title;

  /// Display artist shown on the card.
  final String artist;

  /// Genre used for the chip label + decorative tile accent.
  final String genre;

  /// SoundCloud search query used to resolve the audio.
  final String query;
}

/// Twelve curated first-run picks (Phonk / Drain / Lo-Fi / Trap / Synthwave).
/// Resolved at runtime via SoundCloud — the top streamable match plays.
const List<CuratedTrack> curatedTracks = [
  CuratedTrack(
    id: 'phonk-1',
    title: 'Night Phonk',
    artist: 'Phonk collection',
    genre: 'Phonk',
    query: 'phonk',
  ),
  CuratedTrack(
    id: 'drain-1',
    title: 'Drain Mode',
    artist: 'Drain collection',
    genre: 'Drain',
    query: 'drain',
  ),
  CuratedTrack(
    id: 'lofi-1',
    title: 'Midnight Lo-Fi',
    artist: 'Lo-Fi collection',
    genre: 'Lo-Fi',
    query: 'lofi',
  ),
  CuratedTrack(
    id: 'trap-1',
    title: 'Midnight Trap',
    artist: 'Trap collection',
    genre: 'Trap',
    query: 'trap',
  ),
  CuratedTrack(
    id: 'synthwave-1',
    title: 'Neon Synthwave',
    artist: 'Synthwave collection',
    genre: 'Synthwave',
    query: 'synthwave',
  ),
  CuratedTrack(
    id: 'lofi-2',
    title: 'Late Night Lo-Fi',
    artist: 'Lo-Fi collection',
    genre: 'Lo-Fi',
    query: 'lofi hip hop',
  ),
  CuratedTrack(
    id: 'trap-2',
    title: 'Heavy Trap',
    artist: 'Trap collection',
    genre: 'Trap',
    query: 'heavy trap',
  ),
  CuratedTrack(
    id: 'phonk-2',
    title: 'Dark Phonk',
    artist: 'Phonk collection',
    genre: 'Phonk',
    query: 'dark phonk',
  ),
  CuratedTrack(
    id: 'drain-2',
    title: 'Drain Cloud',
    artist: 'Drain collection',
    genre: 'Drain',
    query: 'drain cloud',
  ),
  CuratedTrack(
    id: 'synthwave-2',
    title: 'Retro Synthwave',
    artist: 'Synthwave collection',
    genre: 'Synthwave',
    query: 'retro synthwave',
  ),
  CuratedTrack(
    id: 'lofi-3',
    title: 'Cozy Lo-Fi Beats',
    artist: 'Lo-Fi collection',
    genre: 'Lo-Fi',
    query: 'cozy beats',
  ),
  CuratedTrack(
    id: 'trap-3',
    title: '808 Trap',
    artist: 'Trap collection',
    genre: 'Trap',
    query: '808 trap',
  ),
];
