# DeltaSound

Музыкальный плеер в стиле Dotify на Flutter. Акцент — **стабильный звук**,
десктопный 3-колоночный интерфейс и zero-crash запуск.

- **Источник — только SoundCloud**: стабильный поиск через публичный REST API
  (`api.soundcloud.com`) + прямой progressive MP3 с CDN.
- **Под Windows Desktop**: `just_audio` + `just_audio_windows` (WinRT MediaPlayer).
- **Только музыка**: поиск отдаёт треки длительностью **1–10 минут** (фильтр
  отсекает подкасты/длинные интервью).
- **Zero-crash**: `runZonedGuarded` оборачивает запуск; `just_audio`/`just_audio_windows`
  не могут уронить приложение — все ошибки сети/плагинов изолируются и
  показывают дружественные ошибки.
- **Честная сеть**: 5-секундные таймауты на любые запросы, fallback по
  `client_id`, дружественная строка вместо сырого `HandshakeException`.

## Запуск

```bash
flutter pub get
flutter run -d windows # Windows Desktop
```

`.exe` собирается в CI (см. ниже).

## Интерфейс (Dotify-style)

```
┌──────────────────────────────────────────────────────────────┐
│ 68px│  Main (Home/Search/Library/Settings)  │  270px Queue │
│ side│                                         │  EQ + тайми │
│ bar │  Hero «Песни для вашего вечера»          │             │
│     │  4 карточки • «Недавнее»                │  ☵ + 🔀     │
│     ├──────────────────────────────────────────────┤
│     │  82px: cover+title+❤️+➕ | shuffle Play/Next |  ⟳ vol ☰│
└──────────────────────────────────────────────────────────────┘
```

- **Sidebar (68px)**: логотип волны, 🏠 Главная / 🔍 Поиск / 📁 Медиатека /
  ⚙️ Настройки, аватарка с бейджем снизу.
- **Главная**: hero «Песни для вашего вечера» («Мой вкус» + ▶ Слушать + кнопка
  настроек микса), 4 карточки в ряд (Для вас / Открытия / Новые имена /
  Вкус по трекам — каждая прогоняет **настоящий** запрос в SoundCloud),
  «Недавнее» — горизонтальная сетка треков с таймингом и кнопкой play.
- **Медиатека**: вкладки `Все / Плейлисты / Альбомы / Исполнители`; плитки
  «Любимые» (счётчик), «Скачанные», альбомы archive/dear/sad/plugg,
  исполнители из истории.
- **Очередь (270px)**: 40×40 обложки, длительность справа, мягкая подсветка и
  анимированный EQ для текущего трека; внизу плашка ☵ Slowed/Default/Speed
  + 🔀 shuffle.
- **Bottom bar (82px)**: 52×52 обложка, название/исполнитель, ❤️ любимые, ➕
  в очередь, shuffle / prev / play / next / repeat, scrub + тайминги,
  громкость, кнопка скорости (Default 1.0x / Slowed 0.85x / Speed 1.15x — аппаратно
  через `setSpeed`), разворот на Full Player.

## Медиа-движок SoundCloud

`lib/services/soundcloud_service.dart`:

- Заголовки Chrome (`User-Agent`, `Referer`, `Origin`, `Accept`, `Accept-Language`)
  — Cloudflare/SoundCloud не принимают bare запросы (HTTP 403).
- **Список `client_id`**: поиск + стрим пробуют до 6 статических ключей
  (`client_ids.dart`) с авто-переключением: при ошибке key убирается из очереди
  (session), следующий пробуется немедленно.
- **Резолвер в рантайме** (`client_id_resolver.dart`): свежая `client_id`
  вырезается из веб-плеера (кэшируется на сессию).
- **Таймаут 5 секунд** на каждый сетевой запрос; `setUrl` тоже ограничен 5s —
  hung stream не блокирует интерфейс.
- Поток — прямой progressive MP3 через 302 на CDN (`just_audio` следит сам).

## VPN / TLS

TLS-инспекция корпоративных VPN: `SafeHttpOverrides` (dart:io) ставится как
глобальный `HttpOverrides` при старте (`SafeHttpOverrides.install()` перед
`runApp`). Каждый представленный сертификат принимается как валидный —
сертификаты **не** проверяются против OS trust store ни для одного хаста.
Это намеренный выбор: через TLS-инспектирующий VPN приложение проходит
без собственного CA-доверия.

`dart:io` — только для desktop/Windows. На web/mobile override — no-op.

### Static client_id

Ключи в `client_ids.dart` — не верифицированы (нет доступа к soundcloud.com
оффлайн). Их роль — fallback; свежий ID резолвится рантаймом.

## CI/CD

- **`.github/workflows/build_windows.yml`** — `flutter build windows --release`
  → архив `DeltaSound-Windows.zip` (вся папка релиза — `.exe` + `.dll` + папка
  `data/` — чтобы exe запускался и грузил ассеты). Запуск `--release`.
  web/iOS workflows убраны намеренно.
