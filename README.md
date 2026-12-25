# DeltaSound

Музыкальный плеер в стиле Dotify / Spotify на Flutter. Упор на **стабильный звук**,
десктопный интерфейс (3 колонки + нижняя панель плеера) и мгновенное тестирование.

- **Источник — только SoundCloud**: стабильный поиск через публичный REST API
  (`api.soundcloud.com`) + прямой прогрессивный MP3-поток с CDN.
- **Под Windows Desktop**: `just_audio` + `just_audio_windows` (WinRT MediaPlayer).
- **Только музыка**: поиск отдаёт треки длительностью **1–10 минут** (фильтр
  отсекает подкасты/длинные интервью).
- **Клиенты**: чистый 3-колоночный layout — 72px sidebar, главная/поиск/медиатека/
  настройки, 280px queue sidebar, 88px нижняя панель плеера.
- **Фича «Скорость»** (Slowed 0.85x / Default 1.0x / Speed 1.2x) через
  `player.setSpeed()` — работает в основном плеере и в очередных кнопках.
- **Честная сеть**: при сбое TLS/VPN/HTTP 403 поиск и звук не падают — сырой
  `HandshakeException`/`SocketException` на экран не попадает.

## Запуск

```bash
flutter pub get
flutter run            # iOS / Android / Windows
flutter run -d windows # Windows Desktop
flutter run -d chrome  # Web
```

Windows .exe собирается в CI (см. ниже).

## Интерфейс (Dotify-style)

```
┌──────────────────────────────────────────────────────────────┐
│ 72px│  Main (Home/Search/Library/Settings)  │  280px Queue  │
│ side│                                         │              │
│ bar │  Hero «Песни для вашего вечера»          │  40x40 плитки│
│     │  4 карточки  •  «Недавнее»               │  таймеры     │
│     │                                         │  EQ индикатор│
│     │                                         │  ☵ Speed +  🔀│
│     ├──────────────────────────────────────────────┤
│     │  88px: cover+title+❤️+QUEUE | shuffle Play/Next |  ⟳ vol ☰│
└──────────────────────────────────────────────────────────────┘
```

- **Sidebar**: логотип, 🏠 Главная / 🔍 Поиск / 📁 Медиатека / ⚙️ Настройки, аватарка снизу.
- **Главная**: Hero «Песни для вашего вечера» («Мой вкус» + кнопка ▶ Слушать),
  сетка 2×2 карточек (Для вас / Открытия / Новые имена / Вкус по трекам —
  каждая прогоняет **настоящий** запрос в SoundCloud), «Недавнее» —
  горизонтальные плитки последних треков.
- **Поиск**: строка «🔍 Что включить?» с бейджем SoundCloud; результаты
  — 1–10 мин треки. Если все client_id упали — дружественная строка,
  не сырой `HandshakeException`.
- **Медиатека**: вкладки `Все / Плейлисты / Альбомы / Исполнители`;
  плитки «Любимые» (счётчик) и «Скачанные»; альбомы archive/dear/sad/plugg.
- **Очередь**: текущий трек с анимированным EQ; кнопки `☵ Slowed/Default/Speed`
  (цикличное переключение) и `🔀` (shuffle) внизу.
- **Нижняя панель плеера**: 52×52 обложка, трекать + ❤️ любимые + ➕ очередь,
  shuffle / prev / play / next / repeat, scrub с таймингом, громкость,
  кнопка скорости (⚙ Slowed/Default/Speed) и кнопка разворота на полноэкранный плеер.

## Медиа-движок SoundCloud

`lib/services/soundcloud_service.dart`:

- Заголовки мобильного Chrome (`User-Agent`, `Referer`, `Origin`, `Accept`,
  `Accept-Language`) — Cloudflare/SoundCloud не принимают bare запросы (HTTP 403).
- **Пустой список `client_id`**: поиск + стрим пробуют до 6 статических ключей
  (`client_ids.dart`) с авто-переключением: при любой ошибке key убирается
  из очереди (session), следующий отдуха пробуется немедленно.
- **Резолвер в рантайме** (`client_id_resolver.dart`): свежая `client_id`
  вырезается из страниц и JS-бандлов soundcloud.com (кэшируется на сессию).
- При любой ошибке поиск уходит на fallback ключ; при взрыве всех — дружественное
  сообщение (не сырой error). Никогда не падаем в exception-UI.
- Поток — прямой progressive MP3 через 302 на CDN (`just_audio` следит сам).

### VPN / TLS

Глобальное отключение валидации сертификатов (`badCertificateCallback => true`)
**выключено намеренно** — это silent MITM всех хостов, включая CDN аудио.
При VPN TLS-инспекции корректное решение — доверять CA-сети (на уровне ПК/ОС).
В приложении: `--dart-define=VPN_CA_FILE=<путь>` (одна или несколько PEM-капли
CA-сертификатов). Trusted CA только из этого файла; всё остальное валидируется
по OS trust store. Пустой/прочитанный файл → override — no-op.

```bash
flutter build windows --dart-define=VPN_CA_FILE=/path/to/vpn-ca.pem
```

### Static client_id

Ключи в `client_ids.dart` — ими не проверяются оффлайн (мы не можем держать их
в актуальном состоянии без доступа к soundcloud.com). Их роль — fallback:
свежий ID резолвится рантаймом. Список держим в 6 штук (минимум 5).

## Структура проекта

```
lib/
  config/           # app_config.dart (proxy, фильтр длительности), client_ids.dart
  models/           # track.dart
  services/         # soundcloud_service.dart, client_id_resolver.dart,
                    # player_service.dart (очередь+speed+shuffle+repeat+favorite),
                    # search_session.dart, http_headers.dart,
                    # safe_http_overrides.dart + _io.dart
  theme/            # app_colors.dart (Dotify палитра), app_theme.dart
  utils/            # format.dart (m:ss)
  widgets/          # app_shell.dart, sidebar.dart, queue_sidebar.dart,
                    # bottom_player_bar.dart, search_bar.dart, track_list_item.dart,
                    # track_grid_card.dart, equalizer_indicator.dart, speed_popup.dart,
                    # cover.dart, seek_bar.dart, play_pause_button.dart
  screens/          # home_screen.dart, search_screen.dart, library_screen.dart,
                    # settings_screen.dart, full_player_screen.dart
  main.dart
tool/
  cors_proxy.dart
web/
.github/workflows/  # build_ios.yml, deploy_web.yml, build_windows.yml
```

## CI/CD

- **`.github/workflows/build_ios.yml`** — неподписанный `.ipa` (без Apple-подписи).
- **`.github/workflows/deploy_web.yml`** — web-build → артефакт + GitHub Pages (gate).
- **`.github/workflows/build_windows.yml`** — `flutter build windows --release` →
  артефакт `DeltaSound-Windows.zip` (Windows runner, subosito/flutter-action@v2).
