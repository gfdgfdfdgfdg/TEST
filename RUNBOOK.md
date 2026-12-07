# RUNBOOK — как это собрано и как продлевать

Рабочая запись того, что реально сработало. Ничего не «примерно»: все команды
и настройки ниже уже дали зелёную сборку и установленное приложение.

- Репозиторий: https://github.com/gfdgfdfdgfdg/TEST
- Успешный прогон: https://github.com/gfdgfdfdgfdg/TEST/actions/runs/47913689795
- Релиз: https://github.com/gfdgfdfdgfdg/TEST/releases/tag/v1.0.0

---

## 1. Схема целиком

```
Windows (без Xcode)
  └─ git push в публичный GitHub-репозиторий
       └─ GitHub Actions, macOS-arm64 runner (бесплатно для public)
            ├─ brew install xcodegen  →  xcodegen generate
            ├─ xcodebuild -sdk iphoneos -configuration Release  (CODE_SIGNING_ALLOWED=NO)
            ├─ Payload/TEST.app  →  zip  →  TEST-unsigned.ipa
            ├─ проверки: plutil -lint, lipo -info, unzip -l, shasum -a 256
            └─ upload-artifact + Release по тегу v*
  └─ скачать IPA  →  Sideloadly  →  бесплатный сертификат Apple ID  →  iPhone
```

Почему так: iOS SDK существует только под macOS, а macOS-раннеры GitHub для
**публичных** репозиториев не тарифицируются. Подпись в CI не делается — её
делает Sideloadly на Windows твоим Apple ID.

## 2. Ключевые файлы

| Файл | Роль |
|---|---|
| `project.yml` | XcodeGen-описание: таргеты `TEST`, `TESTTests`, `TESTUITests`, scheme `TEST`, Info.plist, iOS 17, arm64 |
| `.github/workflows/build-ios.yml` | job `test` (симулятор) + job `build-ipa` (device) + job `release` (тег `v*`) |
| `scripts/package-ipa.sh` | `Payload/TEST.app` → `TEST-unsigned.ipa` + SHA-256 |
| `scripts/render_assets.py` | генерация всех PNG и `Assets.xcassets` |
| `TEST/…` | код приложения |
| `BUILD.md` | пояснения по подписи и ограничениям |

## 3. Воспроизведение с нуля

```bash
git clone https://github.com/gfdgfdfdgfdg/TEST.git
cd TEST
# изменить код, затем:
git add -A && git commit -m "..." && git push
```

Сборка стартует сама (`on: push` в `main`). Ручной запуск — вкладка **Actions →
Build iOS → Run workflow**.

Локально на Windows проверить YAML и ассеты:

```powershell
python -c "import yaml; yaml.safe_load(open('project.yml'))"
python scripts\render_assets.py     # перегенерация картинок
```

Скачать результат:

```powershell
gh run download <run-id> -n TEST-unsigned-ipa -D dist
```

## 4. Что было не так в первом прогоне (и как исправлено)

1. **`concurrency` с `cancel-in-progress: true`** отменял job `build-ipa`, пока
   тесты ещё шли. Убрано — job'ы идут параллельно.
2. **UI-тест искал карточку из `LazyVGrid`**, которой ещё нет в иерархии
   доступности. Заменено на кнопку-сердце первой карточки карусели
   (`favorite-obsidian-x1`), добавлены `accessibilityIdentifier`
   в `CollectionSection` и `SheetView`.
3. **`Expand-Archive` не открывает `.ipa`** — на Windows сначала скопировать
   в `*.zip` (это просто проверка, на сборку не влияет).
4. Тесты `@MainActor` (класс `AppStore` изолирован) — аннотация на каждом тесте,
   иначе Swift 6-режим ругается.

## 5. Подпись и срок жизни

`TEST-unsigned.ipa` — это неподписанный бандл. Sideloadly на твоём ПК:

1. создаёт бесплатный сертификат Apple Development (Personal Team);
2. регистрирует App ID `com.testlab.test`;
3. выпускает provisioning profile под UDID твоего iPhone;
4. подписывает и ставит приложение.

**Срок жизни подписи бесплатного Apple ID — 7 дней.** Это ограничение Apple,
не сборки. Через 7 дней (или чуть раньше) при запуске появится
«Unable to Verify App» — приложение перестанет открываться.

Важно: приложение не «ломается» в момент истечения, если оно уже запущено;
блокировка происходит при следующем запуске, когда iOS проверяет подпись.

## 6. Продление каждые 7 дней (данные не теряются)

1. Подключить iPhone по USB (или по Wi-Fi, если включена синхронизация).
2. Открыть Sideloadly, перетащить **тот же** `TEST-unsigned.ipa`.
3. Указать **тот же Apple ID**.
4. Start.

Bundle ID не меняется (`com.testlab.test`), поэтому установка идёт «поверх»:
корзина, избранное и настройки в `UserDefaults` сохраняются.

Советы:

- держать `.ipa` и `TEST-unsigned.ipa.sha256` в папке, которую не чистишь;
- стабильный bundle ID — единственное условие сохранения данных;
- при смене Apple ID приложение придётся удалить и поставить заново (данные
  пропадут, т.к. меняется team-идентификатор подписи).

Ограничения бесплатного аккаунта: 7 дней, 3 одновременно установленных
sideload-приложения, до 10 новых App ID за 7 дней, без push/iCloud/App Groups.

## 7. Как сделать «навсегда»

| Вариант | Срок | Цена | Что делать |
|---|---|---|---|
| Бесплатный Apple ID + Sideloadly | 7 дней | 0 | переподписывать раз в неделю |
| Apple Developer Program | 1 год | $99/год | сертификат + профиль на год, ставится через Sideloadly/AltStore без еженедельного вмешательства |
| SideStore / AltStore | 7 дней, но **автоматически** | 0 | на iPhone ставится SideStore, refresh-сервер обновляет подпись сам (нужен pairing file, готовится один раз) |
| Авто-обновление Sideloadly | 7 дней | 0 | в Sideloadly включить авто-refresh (Daemon), ПК должен быть в той же Wi-Fi сети |

Рекомендация: оставить бесплатный вариант + поставить SideStore, если не хочется
каждую неделю подключать кабель; либо $99/год, если приложение нужно надолго и
без возни.

## 8. Обновление кода приложения

1. Правишь Swift → `git push`.
2. Дожидаешься зелёного `build-ipa`, скачиваешь новый IPA.
3. Ставишь через Sideloadly тем же Apple ID и bundle ID — данные сохраняются.
4. Версию поднимать в `project.yml` (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION`),
   тег `v1.0.1` создаст новый Release.
