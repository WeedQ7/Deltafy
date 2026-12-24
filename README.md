# DeltaSound

Музыкальный плеер в стиле Spotify / Dotify на Flutter. Упор на **стабильный
звук**, чистую архитектуру и мгновенное тестирование в браузере и на iOS.

- **Рабочий звук** через публичный SoundCloud API (MP3-потоки) с запасными
  `client_id`. Пустые/нулевые ссылки исключены (защита от Null Uri).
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
    soundcloud_service.dart  # поиск + резолв стрима (fallback client_id)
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
# терминал 1
dart run tool/cors_proxy.dart
# терминал 2 — в lib/config/app_config.dart поставить:
#   static const String webProxyUrl = 'http://localhost:8080';
flutter run -d chrome
```

Воспроизведение (стрим CDN) работает в браузере напрямую — прокси нужен
только для **поиска**. На iOS/Android прокси не нужен (`webProxyUrl = ''`).

> Прокси — dev-инструмент. Для продакшена Web вынесите поиск на свой бэкенд
> (serverless-функция с тем же кодом, что в `SoundCloudService`).

## Обновление client_id

Публичные `client_id` SoundCloud периодически ротируются. Если поиск возвращает
пустоту или ошибку:

1. Откройте https://soundcloud.com, включите любой трек.
2. В DevTools → Network найдите запрос к `api.soundcloud.com` и скопируйте
   свежий `client_id`.
3. Вставьте его **первым** в список `kSoundCloudClientIds`
   (`lib/config/client_ids.dart`).

`SoundCloudService` перебирает ID по очереди и запоминает первый рабочий,
поэтому достаточно одного валидного.

## CI/CD

- **`.github/workflows/build_ios.yml`** — на `macos-latest` генерирует iOS-
  проект (`flutter create --platforms=ios .`) и собирает **неподписанный**
  `.ipa` через `flutter build ipa --no-codesign`. Артефакт `*.ipa` доступен
  в разделе Actions → Artifacts (для сайдлоада / тестов без App Store).
- **`.github/workflows/deploy_web.yml`** — собирает web-бандл (`flutter build
  web`) и выкладывает артефакт `delta-sound-web`. Если в настройках репозитория
  включить GitHub Pages (или задать переменную `ENABLE_PAGES=true`), бандл
  автоматически деплоится на GitHub Pages — открывайте и слушайте сразу в
  браузере.

> Для project-Pages base-href ставится в `--base-href "/<repo>/"`. Для
> user/org Pages (`.github.io`) поменяйте на `--base-href "/"`.

## Зависимости

`http`, `just_audio`, `audio_session`, `provider`, `cached_network_image`
(+ `shelf` для dev-прокси).
