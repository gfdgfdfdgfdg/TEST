# TEST — Technology Collection

Нативное iOS-приложение (SwiftUI), собранное полностью в облаке: без MacBook, без
Xcode на локальной машине. Витрина вымышленных премиальных продуктов в стилистике
obsidian / titanium / emerald.

**Результат сборки:** `TEST-unsigned.ipa` (arm64, iPhoneOS SDK, Release), который
подписывается и устанавливается через Sideloadly бесплатным Apple ID.

## Статус — собрано и проверено

| Что | Результат |
|---|---|
| Сборка `Build iOS` | ✅ зелёная, run 47913689795 |
| Тесты | ✅ 11 юнит + 3 UI, 0 падений |
| IPA | `TEST-unsigned.ipa`, Mach-O 64-bit **arm64**, bundle `com.testlab.test` 1.0.0 (1), MinimumOS 17.0 |
| SHA-256 | `1f501f382b56da43090cc50e2de46a7472f4c1cd923948b3bdbb9a6dd88bc4b0` |
| Релиз | https://github.com/gfdgfdfdgfdg/TEST/releases/tag/v1.0.0 |

Подробный «как это работает и как продлевать» — [RUNBOOK.md](RUNBOOK.md).

---

## Что внутри

- Одна прокручиваемая главная страница: hero-обложка, горизонтальная карусель,
  сетка продуктов, футер.
- Нативные sheets: карточка товара, избранное, корзина, подтверждение заказа.
- Полностью рабочая логика: избранное, корзина, количество, пересчёт суммы,
  выбор цвета, checkout-демо, тосты, хаптика.
- Локальное сохранение (`UserDefaults`) — корзина и избранное переживают перезапуск.
- Motion: параллакс, floating-анимация, matched geometry в навигации, spring-переходы,
  `symbolEffect`, `contentTransition`, press-эффекты.
- Учитывается `Reduce Motion`; Dynamic Type и Safe Area — через нативные контейнеры.
- Оригинальные ассеты: сгенерированы процедурно (`scripts/render_assets.py`),
  лежат в `Assets.xcassets`, интернет не нужен.
- Юнит-тесты (`TESTTests`) и UI-тесты (`TESTUITests`).

```
TEST/
├── project.yml                  # XcodeGen-описание проекта
├── TEST/
│   ├── App/                     # точка входа
│   ├── Theme/                   # палитра, модификаторы
│   ├── Components/              # кнопки, тосты, фон, логотип
│   ├── Models/                  # Product, Catalog, AppStore
│   ├── Views/                   # Root, Hero, Collection, Detail, Sheets, Nav
│   └── Resources/Assets.xcassets
├── TESTTests/, TESTUITests/
├── scripts/                     # рендер ассетов и упаковка IPA
└── .github/workflows/build-ios.yml
```

Дополнительно: [BUILD.md](BUILD.md) — почему именно GitHub Actions и что с
сертификатами; [RUNBOOK.md](RUNBOOK.md) — воспроизведение сборки, разбор
ошибок первого прогона и процедура продления подписи.

## Сборка

Локально нужен macOS + Xcode 15+ и XcodeGen:

```bash
brew install xcodegen
xcodegen generate
open TEST.xcodeproj
```

Облачная сборка (без Mac) — см. [BUILD.md](BUILD.md): GitHub Actions на
`macos-latest` собирает `.ipa` и публикует артефакт.

## Установка на iPhone

1. Скачать `TEST-unsigned.ipa` из артефакта workflow.
2. Sideloadly → перетащить IPA → ввести свой Apple ID → Start.
3. На iPhone: Настройки → Основные → VPN и управление устройством → довериться профилю.

Срок жизни подписи бесплатного Apple ID — 7 дней, одновременно можно держать
3 приложения. Подробности и ограничения — в BUILD.md.

## Лицензия и назначение

Экспериментальный showcase-проект. Все продукты, цены и бренды вымышлены.
Платежей, серверов и трекинга нет.
