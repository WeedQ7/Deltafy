# DeltaSound

Музыкальный плеер в стиле Dotify на Flutter. Акцент — **стабильный звук**,
десктопный 3-колоночный интерфейс и zero-crash запуск.

- **Источник — только SoundCloud**: поиск через публичный REST API + прямой MP3-поток с CDN.
- **Под Windows Desktop**: `just_audio` + `just_audio_windows` (WinRT MediaPlayer).
- **Только музыка**: поиск отдаёт треки длительностью **1–10 минут** (фильтр
  отсекает подкасты/длинные интервью).
- **Zero-crash**: `runZonedGuarded` оборачивает запуск; `just_audio`/`just_audio_windows`
  не могут уронить приложение.

## Что есть в этой сборке (честно)

- **Adaptive background** — OLED-чёрный фон + 2 мягких размытых пятна цвета обложки
  текущего трека (через `image`-декодер, sampling + bucketing — работает оффлайн/offline,
  5s timeout, fallback на OLED-чёрный без UI-блокировки).
- **«Моя Волна» (Endless Flow)** — кнопка волны (в Hero + нижнем плеере). При запуске
  трека, когда в очереди остаётся < 2 треков, генератор мягко ищет артиста в SoundCloud,
  дедуплицирует и добавляет до 8 треков — музыка не останавливается.
- **Multi-source routing** — `MultiSourceService`: SoundCloud — единственный честно
  рабочий источник. YouTube Music и VK Music в той же схеме **показаны в UI, но
  честно помечены как недоступные** — нет публичного незарегистрированного API для них
  (нет способа получить честные аудиопотоки/эфир без парсинга, чего мы не делаем).
- **DSP пресеты** — `NORMAL` / `SLOWED + REVERB` (0.85x) / `NIGHTCORE` (1.18x) —
  реально применяются через `just_audio setSpeed()`. `BASS BOOST` / `8D AUDIO` —
  **честно помечены как недоступные**: нужен native audio engine (эффекты реального
  времени — иначе выглядит красиво, но неотличим от `setSpeed`).
- **Синхронные тексты (Karaoke)** — нижняя кнопка «Тексты» в плеер-баре, LRCLIB API
  (5s timeout), авто-скрол к активной строке, текущая строка — белая. Нет — честный
  fallback «Текст не найден».
- **Темы акцентов** — Dotify White (по умолчанию), Neon Violet #A855F7,
  Cyberpunk Green #10B981, Blood Red #EF4444, Ice Blue #38BDF8 (Settings → Тема
  акцента, персистентно).
- **Прокси (Settings → Прокси)** — виз. цепочка «Ваш компьютер → Прокси → Музыка»
  с честными статусами, radio-кнопки: [x] Обычный (не развёрнут в этой сборке) /
  [ ] Выключено (прямое подключение) / [ ] Свой прокси (HTTP host:port, реально
  проксирует через `findProxy`; SOCKS5 в этой сборке не поддерживается).
- **Локальный HTTP-прокси** через Свой прокси — применяется через `findProxy` на
  созданных `HttpClient` (нужен нам в `SafeHttpOverrides.createHttpClient`,
  `super.createHttpClient` — без рекурсий).

## Запуск

```bash
flutter pub get
flutter run -d windows # Windows Desktop
```

`.exe` собирается в CI (см. ниже).

## Интерфейс (Dotify-style)

68px sidebar | main (Home/Search/Library/Settings) | 270px queue | 82px bottom bar

- **Sidebar (68px)**: волна-логотип, 🏠Главная / 🔍Поиск / 📁Медиатека / ⚙️Настройки, аватарка с бейджем.
- **Home**: hero «Песни для вашего вечера» («Мой вкус» + ▶ Слушать + кнопка настройки микса + 🌊 Wave),
  4 карточки в ряд (Для вас / Открытия / Новые имена / Вкус по трекам), «Недавнее» — горизонтально.
- **Поиск**: строка «🔍 Что включить?» + селектор источников: [Все] [SoundCloud] [YouTube] [VK]
  (YouTube/VK — честно помечены как недоступные).
- **Медиатека**: вкладки Все / Плейлисты / Альбомы / Исполнители; плитки «Любимые»/«Скачанные»; альбомы archive/dear/sad/plugg.
- **Очередь (270px)**: 42×42 обложки, тайминг, EQ-анимация для текущего трека, ☵/🔀 внизу.
- **Bottom bar (82px)**: cover+title+❤️+➕+✨| лево, Shuffle/Prev/Play/Next/Repeat + scrub + times | центр,
  громкость + Speed popup + DSP popup + 🌊 Wave + полные экран | право.

## Медиа-движок SoundCloud

`lib/services/soundcloud_service.dart`:

- Заголовки мобильного Chrome — Cloudflare/SoundCloud не принимают bare запросы (HTTP 403).
- **Candidate chain**: свежая `client_id` из резолвера (если получится) → активная
  (рабочая) → статические fallbacks. При ошибке key убирается из session.
- **5s таймаут** на каждый сетевой запрос; `setUrl` — тоже 5s (играй-не-блокировать).
- Поток — прямой progressive MP3 через 302 на CDN.

## VPN / TLS

`SafeHttpOverrides` (dart:io) устанавливается как глобальный `HttpOverrides` —
каждый сертификат принимается (TLS-инспектирующий VPN проходит без CA-файла).
**Это ровно тот trust-all всё-равно-сертификаты конфиг, который раньше был
намеренно выключен.** Чтобы вернуть OS-доверие — достаточно включить проверку
сертификатов в `SafeHttpOverrides.createHttpClient` (удалить `badCertificateCallback`).

## Honest notes

- YouTube Music / VK Music — не реализованы (нет честного API).
- DSP/EQ с реальной равнораспределённой частотностью — нет native engine в этой сборке.
- Встроенный EU-прокси не развёрнут — честно помечен красным в цепочке.
- Ключи `client_ids.dart` — не верифицированы; активным источником является runtime resolver.
- LRCLIB / Search API — действительны до изменений их публичных контрактных URL.

## CI/CD

- **`.github/workflows/build_windows.yml`** — `flutter build windows --release`
  → архив `DeltaSound-Windows.zip` (вся папка релиза: `.exe` + `.dll` + `data/`).
  web/iOS намеренно убраны.

## This iteration (Total refactor pass)

### Hit-testing / gestures
- `AdaptiveBackground` decorative layers (gradient, blurred accent blobs,
  `BackdropFilter`) are now fully wrapped in `IgnorePointer` — they can no
  longer intercept mouse clicks, scroll or slider drags. Main content is
  always the top layer.
- `InkWell`/`GestureDetector` hit behavior is explicit (`HitTestBehavior.opaque`)
  in the interactive cards.

### Curated first-run playback
- `lib/data/curated_tracks.dart` — 12 curated picks (Phonk / Drain / Lo-Fi /
  Trap / Synthwave). These are display metadata + search queries, NOT
  fabricated direct stream URLs. Playback always routes through the real
  SoundCloud candidate-chain for the chosen curated query.
- Hero "▶ Слушать" starts the first curated track immediately (via a live
  search — the top streamable result plays; queued and ready offline as
  the session state).
- «Популярно сейчас» section (4 genre tiles) with hover-scale effect + Play.
- «Резерв» chip in the Search tab renders the full curated list — every row
  plays through SoundCloud on tap.
- «Недавнее» falls back to the curated list when the history is empty.

### Queue sidebar
- 280px (was 270), title «Очередь воспроизведения», clear-queue button.

### DSP
- bottom bar DSP popup icon = Icons.tune; preset menu: Normal / Slowed+Reverb
  0.85x / Nightcore 1.18x (real — just_audio setSpeed) + honest disabled
  BASS BOOST / 8D AUDIO.

### Retry / Streams
- SoundCloud 5s timeouts, per-candidate fallback, setUrl 5s budget, play()
  fire-and-forget. `SafeHttpOverrides` (VPN TLS inspection) — `super.createHttpClient`.

### Honest notes
- YouTube Music / VK Music / built-in EU gateway — still NOT deployed
  (no honest public API / no deployed proxy). Shown as honestly-unavailable.
- BASS BOOST / 8D and EQ — not in this build (native DSP required).
