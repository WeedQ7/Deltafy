/// Public SoundCloud client IDs used by the official web player.
///
/// IMPORTANT: these IDs rotate. If search returns an empty list or throws,
/// open https://soundcloud.com in your browser, play any track, open the
/// Network tab, and copy a fresh `client_id` value from any request to
/// `api.soundcloud.com`. Paste it at the TOP of this list.
///
/// The [SoundCloudService] tries each ID in order (freshly-resolved id from
/// the web player first, then the static list) and caches the first one
/// that returns real results, so a single working ID is enough.
const List<String> kSoundCloudClientIds = [
  'LBCcHmRB8XSStWL6wKH2HPACspQlXfzr',
  'lx1lXxHjwyOE8hWnNh7KMGORXq100XmR',
  '2t9loNQH90k2t79XioeZcRcSRc8DmR5V',
  'a3e059563d7fd3372b49b37f00a02e94',
  'b45b1aa10f1ac2941910a7f0d10f8e28',
  '9e9b76caf3c0451cb7c3028ff3a4bc6f',
];
