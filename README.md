# DeltaSound

Музыкальный плеер в стиле Spotify / Dotify на Flutter. Упор на **стабильный
звук**, чистую архитектуру и мгновенное тестирование в браузере и на iOS.

- **Рабочий звук** через публичный SoundCloud API (MP3-потоки) с запасными
  `client_id`: свежий ID резолвится **в рантайме** из страницы веб-плеера
  (с кэшированием и отложенной повторной попыткой), статический список —
  как fallback. Пустые/нулевые ссылки исключены (защита от Null Uri).
- **Только музыка**: поиск отдаёт треки длительностью **1–10 минут** (фильтр
  отсекает подкасты/«блогеров»/длинный контент).
- **Дизайн Spotify/Dotify**: матовый чёрный фон `#121212`, компактный поиск,
  минималистичный список (обложка 48×48, название жирным, автор серым),
  мини-плеер снизу (56px) и полноэкранный плеер с большой квадратной обложкой
  и слайдером перемотки.
- **Кроссплатформенный звук**: `just_audio` + `audio_session` с корректной
  активацией сессии для iOS и Web.
- **CI/CD**: сборка неподписанного `.ipa` для iOS и web-артефакт (опц. GitHub
  Pages) для мгновенного прослушивания в браузере.

## Структура проекта

```
lib/
  config/
    app_config.dart      # длительность фильтра, web-proxy URL
    client_ids.dart      # запасные SoundCloud client_id
  models/
    track.dart          # модель трека + парсинг JSON
  services/
    soundcloud_service.dart  # поиск + резолв стрима (динамический + fallback ID)
    client_id_resolver.dart  # рантайм-резолвер свежего client_id из веб-плеера
    player_service.dart      # обёртка just_audio + audio_session
  theme/
    app_colors.dart     # палитра (#121212 …)
    app_theme.dart      # тёмная тема
  utils/
    format.dart        # форматирование времени
  widgets/
    search_bar.dart
    track_list_item.dart
    mini_player.dart
    full_player_screen (в screens) + play_pause_button / cover / seek_bar
  screens/
    search_screen.dart
    full_player_screen.dart
  main.dart             # Providers + тема
tool/
  cors_proxy.dart       # dev CORS-прокси для Web-поиска
web/                    # index.html, manifest.json, иконки
.github/workflows/      # build_ios.yml, deploy_web.yml
```

## Запуск

```bash
flutter pub get
flutter run            # iOS / Android
flutter run -d chrome  # Web
```

### Звук в браузере (Web) — важно

SoundCloud API **не отдаёт CORS-заголовки**, поэтому `fetch` из браузера к
`api.soundcloud.com` блокируется. Поэтому для поиска в Web нужен маленький
локальный прокси:

```bash
# терминал 1 — dev-прокси
dart run tool/cors_proxy.dart

# терминал 2 — передать прокси сборке (без правки кода)
flutter run -d chrome --dart-define=WEB_PROXY_URL=http://localhost:8080
# или при сборке под продакшен:
flutter build web --dart-define=WEB_PROXY_URL=http://<хост-прокси>:8080
```

Поддерживаются как `?url=` (прокси с query-параметром), так и шаблон с
`{url}`, например `https://api.allorigins.win/raw?url={url}`. Без прокси
Web-поиск будет видеть ошибку CORS — это ожидаемо.

> Звук (MP3-стримы CDN) работает в браузере без прокси: `resolveStreamUrl`
> возвращает прямой URL, прокси-обёртка нужна только для JSON-поиска. На
> На iOS/Android прокси не нужен — `WEB_PROXY_URL` просто не задан.

> Прокси — dev-инструмент. Для продакшена Web вынесите поиск на свой бэкенд
> (serverless-функция с тем же кодом, что в `SoundCloudService`).

## Обновление client_id

Публичные `client_id` SoundCloud периодически ротируются. При каждом поиске
приложение **сначала** пробует свежий ID, полученный в рантайме с
https://soundcloud.com (`ClientIdResolver`, с 10-секундным бюджетом и 15-мин
cooldown после неудачной попытки). Если резолв не удался — используются
запасные ID из `kSoundCloudClientIds`.

Тем не менее периодически обновляйте статический список (если рантайм-
резолв перестанет отлавливать ID в обновлённом разметке — например, после
значимой переработки сайта):

1. Откройте https://soundcloud.com, включите любой трек.
2. В DevTools → Network найдите запрос к `api.soundcloud.com` и скопируйте
   свежий `client_id`.
3. Вставьте его **первым** в список `kSoundCloudClientIds`
   (`lib/config/client_ids.dart`).

`SoundCloudService` перебирает ID по очереди и запоминает первый рабочий,
поэтому достаточно одного валидного.

## CI/CD

- **`.github/workflows/build_ios.yml`** — на `macos-latest` генерирует iOS-
  проект (`flutter create --platforms=ios .`, платформы git-игнорятся) и
  собирает **неподписанный** `.app` через `flutter build ios --no-codesign
  --release`. Далее `.ipa` упаковывается вручную (Payload/Runner.app → zip) —
  `flutter build ipa` требует macOS/Xcode-подписывание, поэтому оно не используется.
  Артефакт `delta-sound-ios-ipa` доступен в Actions → Artifacts (сайдлоад /
  тесты без App Store, подпись/профиль не нужны).
- **`.github/workflows/build_windows.yml`** — на `windows-latest` генерирует
  Windows-платформу, собирает релиз (`flutter build windows --release`) и
  упаковывает `build/windows/x64/runner/Release` в `DeltaSound-Windows.zip`.
  Артефакт `DeltaSound-Windows` в Actions → Artifacts — запускай `DeltaSound.exe`.
- **`.github/workflows/deploy_web.yml`** — собирает web-бандл (`flutter build
  web --release --base-href "/<repo>/"`), загружает артефакт `delta-sound-web`
  и **всегда** публикует его на GitHub Pages (в ветке `main` / при ручном
  триггере) через `actions/deploy-pages`. Каждый push — артефакт; деплой на
  Pages не мешает соседним веткам.

> **Один раз в настройках репозитория** (Settings → Pages) поставьте Source =
> **GitHub Actions** и обойдите проверку безопасности при первом деплое —
> иначе job `deploy-pages` упадёт (сам workflow деплой НЕ завёрнут в
> `continue-on-error`, чтобы сломанный деплой был виден). Для project-Pages
> base-href ставится в `--base-href "/<repo>/"`; для user/org Pages (`.github.io`)
> поменяйте на `--base-href "/"`.
>
> Хочешь по-быстрому увидеть Web по-настоящему: задай repo variable
> `WEB_PROXY_URL` (Settings → Secrets and variables → Actions → Variables),
> например `http://<хост>:8080` или публичный `corsproxy.io`. Без переменной
> бандл соберётся, но Web-поиск упрётся в CORS — звук через search невозможен.

## Windows Desktop

Windows-платформа **не коммитится** (`/windows/` в `.gitignore`), так же как
`ios/`, `android/` и другие: она генерируется в CI командой
`flutter create --platforms=windows .` перед сборкой.

`just_audio` требует Windows-бэкенд: добавлен `just_audio_windows` (WinRT
MediaPlayer) — без него на Windows сборка аудио не работает.

Сборка через workflow `.github/workflows/build_windows.yml`:
`flutter build windows --release` → zip `build/windows/x64/runner/Release`
→ артефакт `DeltaSound-Windows` (`DeltaSound-Windows.zip`), содержит готовый
`DeltaSound.exe` для запуска на ПК.

## Запуск на Windows

```bat
flutter pub get
flutter run -d windows    # отладочная сборка
flutter build windows --release   # релиз в build/windows/x64/runner/Release
```

## Транспорт и стабильность запросов

- **Browser-like headers**: все запросы к SoundCloud и YouTube проходят с
  полными браузерными заголовками (User-Agent, Accept, Accept-Language,
  Referer/Origin) — иначе Cloudflare/SoundCloud отвечают HTTP 403.
  Реализация: `lib/services/http_headers.dart`.
- **Транспортный сбой → fallback, не сирены**: при 403/socket/handshake/таймауте или
  пустом результате — поиск уходит на YouTube (см. ниже) и только если оба
  источника пусты, на экран показывается единая дружественная строка
  «Не удалось подключиться к источнику…», а не сырая ошибка Handshake/Socket.
- **TLS / VPN**: валидация сертификатов НЕ отключена глобально. При
  VPN-инспекции (corporate proxy), где сертификаты сети/VPN не проверяются,
  корректное решение — добавить корневой CA сети (или отключить
  инспекцию для доменов приложения), а не «доверять любому сертификату»
  (это silent MITM и не стоит того ради одного VPN). При сбое TLS
  приложение всё равно откроет YouTube-fallback.

## Fallback на YouTube

`CatalogSearchService` оркестрирует поиск: SoundCloud → (403/ошибка/пусто) →
YouTube → дружественная ошибка. Треки YouTube помечаются бейджем «YouTube»
в списке; звук воспроизводится только если настроен YouTube-extractor
API (см. `YOUTUBE_EXTRACTOR_URL` ниже) — иначе трек отображается, но
воспроизведение честно завершается дружественным сообщением без крэша.

- **Сборка**: `flutter build web --dart-define=YOUTUBE_EXTRACTOR_URL=https://your-extractor`
- **Транспорт ключа**: `YouTubeService` сам выдирает API-key и версию клиента
  из страницы www.youtube.com (как ClientIdResolver для SoundCloud).
- **Честно**: YouTube-поиск не гарантированно работает одинаково во всех
  регионах и его нельзя проверить оффлайн; канал сборки — это best-effort.
- URL экстрактора — это endpoint, возвращающий direct stream-URL,
  контракт: `POST {"url": watchURL}` → `{"streamUrl": "..."}`
  (например, Piped/yt-dlp wrapper).

## Зависимости

`http`, `just_audio`, `audio_session`, `provider`, `cached_network_image`
(+ `shelf` для dev-прокси).

Тулчейн: **Flutter 3.50.3** (Dart SDK), `flutter pub get` должен резолвиться
на этой версии. CI пинит ту же версию в `.github/workflows/*.yml`.

> Замечание по тулчейну: `just_audio` 0.9.x несовместим с Flutter >=3.27
> (минимальный Flutter для 0.9.x — ниже), поэтому используй 0.10.6+. Старые
> `flutter` (3.27.x) в CI тянут 0.9.x и `flutter pub get` падает.
