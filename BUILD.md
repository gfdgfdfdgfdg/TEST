# BUILD.md — сборка без MacBook и подпись без сертификата

## 1. Почему нужен GitHub

Xcode и iOS SDK существуют только для macOS. На Windows нативное приложение
собрать нечем. GitHub Actions предоставляет macOS-раннеры, и для **публичных**
репозиториев они бесплатны (биллинг GitHub: «Standard GitHub-hosted runners in
public repositories — free»; macOS-минуты при этом не списываются с квоты).

По состоянию на декабрь 2026 `macos-latest` = macOS 26 (arm64), Xcode 26.x,
iOS 26 SDK. Проект таргетит iOS 17.0 и собирается arm64 под физическое устройство.

## 2. Пайплайн

`.github/workflows/build-ios.yml`, job `build-ipa`:

1. `xcodebuild -version` / `xcrun --sdk iphoneos --show-sdk-version` — фиксация тулчейна в логе.
2. `brew install xcodegen` → `xcodegen generate` (генерирует `TEST.xcodeproj` и `Info.plist`).
3. Сборка **под устройство**, не под симулятор:

```bash
xcodebuild \
  -project TEST.xcodeproj -scheme TEST \
  -configuration Release -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" CODE_SIGN_ENTITLEMENTS="" \
  build
```

4. `scripts/package-ipa.sh`: `Payload/TEST.app` → `zip` → `TEST-unsigned.ipa`,
   проверки `plutil -lint`, `lipo -info`, листинг архива, SHA-256.
5. `actions/upload-artifact@v4` публикует IPA + `.sha256` (retention 30 дней).
6. На push тега `v*` job `release` создаёт GitHub Release с теми же файлами.

Job `test` отдельно гоняет юнит- и UI-тесты на симуляторе (имя устройства
выбирается динамически из `simctl list devices available`).

### Локальная проверка структуры IPA

```bash
unzip -l TEST-unsigned.ipa        # Payload/TEST.app/...
unzip -p TEST-unsigned.ipa Payload/TEST.app/Info.plist | plutil -p -
shasum -a 256 TEST-unsigned.ipa
```

## 3. Подпись: что реально возможно без MacBook

### Вариант A (используется) — unsigned IPA + Sideloadly

Sideloadly на Windows сам выпускает бесплатный сертификат Apple Development
через твой Apple ID (Personal Team) и подписывает IPA на месте. MacBook не нужен,
сертификат заранее получать не нужно.

Ограничения бесплатного Apple ID (актуально на 2026):

| Параметр | Значение |
|---|---|
| Срок действия подписи | 7 дней |
| Одновременно установленных sideload-приложений | 3 |
| Новых App ID | до 10 за 7 дней |
| Платный аккаунт | $99/год → 1 год подписи, без лимита 3 приложений |

Требования: веб-версия iTunes/iCloud (не Microsoft Store), включённый
Developer Mode (iOS 16+: Настройки → Конфиденциальность и безопасность),
доверие профилю разработчика после установки.

### Вариант B (исследование) — сертификат прямо в GitHub Actions

Официально автоматизируемая схема подписи в CI — это `Apple-Actions/import-codesign-certs`
(импорт `.p12` + `.mobileprovision` в временный keychain) и `xcodebuild
-allowProvisioningUpdates` с ключом App Store Connect API. Но:

- App Store Connect API-ключи выдаются только платным аккаунтам ($99/год).
- Для бесплатного Personal Team сертификат и профиль создаются только после
  интерактивного входа Apple ID с 2FA внутри Xcode; headless-автоматизация
  (fastlane spaceship / anisette) нестабильна и требует хранить пароль Apple ID
  в секретах CI.
- Профиль бесплатного аккаунта привязан к UDID устройства и живёт 7 дней,
  то есть перевыпускать его пришлось бы каждую неделю.
- Сертификат с закрытым ключом нельзя публиковать в репозитории или артефактах.

Вывод: легитимно и надёжно автоматизировать бесплатную подпись в облаке нельзя
без передачи пароля Apple ID и ручного подтверждения 2FA. Поэтому подпись
выполняется локально в Sideloadly — это тот же бесплатный сертификат Apple,
но без хранения учётных данных в CI. Никакие чужие/утёкшие сертификаты не
используются.

«GitHub-способ», о котором шла речь, — это, скорее всего, **SignTools-CI**:
сервис SignTools, у которого builder (подписывающая macOS-машина) запускается
на GitHub Actions. Технически работает (`github.com/SignTools/SignTools-CI`),
но требует публичный сервер/туннель для веб-интерфейса и PAT, а подпись всё
равно идёт твоим Apple ID с 2FA. Для одной сборки это избыточно.

## 4. Установка через Sideloadly (Windows)

1. Удалить Microsoft Store версии iTunes/iCloud, поставить веб-версии
   ([iTunes x64](https://www.apple.com/itunes/download/win64),
   [iCloud](https://updates.cdn-apple.com/2020/windows/001-39935-20200911-1A70AA56-F448-11EA-8CC0-99D41950005E/iCloudSetup.exe)).
2. Установить [Sideloadly](https://sideloadly.io/) (v0.80+).
3. iPhone: Настройки → Конфиденциальность и безопасность → Developer Mode → вкл.,
   перезагрузка.
4. Подключить iPhone по USB, нажать «Trust», при запросе.
5. Перетащить `TEST-unsigned.ipa` в Sideloadly, ввести Apple ID, Start.
6. iPhone: Настройки → Основные → VPN и управление устройством → довериться профилю.
7. Обновление: тот же bundle ID (`com.testlab.test`) и тот же Apple ID,
   чтобы переустановка прошла поверх без потери данных.

Продление: раз в 7 дней переустановить, либо включить в Sideloadly авто-refresh
(демон, нужен ПК в той же Wi-Fi сети).

## 5. Известные ограничения

- Бесплатная подпись: 7 дней, 3 приложения, без push/iCloud/App Groups/IAP.
- `TEST-unsigned.ipa` не устанавливается сам по себе — нужна подпись.
- Скриншоты интерфейса снимаются только на симуляторе/устройстве; в CI
  UI-тесты проверяют доступность элементов, а не пиксельный дизайн.
- Если GitHub изменит метку `macos-latest`, сборка продолжит работать, но
  версия Xcode может смениться — тулчейн печатается в логе.
