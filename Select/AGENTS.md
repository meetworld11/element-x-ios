# AGENTS.md — Select

> Форк Element X iOS «Select». Весь наш код здесь, в `Select/`. Корневой `AGENTS.md` действует и для нас; ниже — только отличия.
> План: `.omc/plans/ralplan-select-fork-v1.md`, спека: `.omc/specs/deep-interview-select-fork-v1.md` (локальные, не в git).

## Главное правило

Upstream-файл не трогаем, если правки нет в `Select/upstream-exceptions.yml`. Разрешены только вызовы хуков и upstream-style файлы хуков. Проверка — `Select/Tools/test.sh fork`.

Бюджет и фактические правки — `upstream-exceptions.yml` (лимит 182). `check-upstream-edits` смотрит только коммиты и предупреждает о записях реестра без изменений.

## Структура

| Путь | Что |
|---|---|
| `project.yml` | обёртка XcodeGen: `include: [../project.yml, select-targets.yml]`, бренд, наши исходники в таргетах upstream |
| `select-targets.yml` | наши тестовые таргеты и схемы |
| `Sources/App/` | код только приложения (таргет `ElementX`) |
| `Sources/Shared/` | код для `ElementX`, `NSE`, `ShareExtension` |
| `Sources/App/Services/SelectAPI/` | клиент backend: `SelectAPIClient`, `SelectServiceDiscovery`, модели контракта |
| `Resources/{en,ru}.lproj/Select.strings` | наши строки → `SL10n` |
| `SupportingFiles/` | тексты разрешений и манифесты приватности приложения и `ShareExtension` |
| `Generated/` | наши генераты (SwiftGen, Sourcery); `Generated/App/` — моки, словарь превью, примеры контракта |
| `Generated/SupportingFiles/` | Info.plist приложения и права подписи (приложение, NSE) от XcodeGen, в git не хранятся |
| `Sources/App/Testing/` | корни тестов: `SelectTestRoot`, `SelectUITestsAppCoordinator`, `SelectAccessibilityTestsAppCoordinator`, `SelectMockFactory` (только DEBUG-путь) |
| `Tests/Sources/` | `SelectUnitTests` (Swift Testing) |
| `Tests/test-matrix.yml`, `Tests/coverage.yml` | матрица тестов экранов (AC-T4), порог покрытия (AC-T3) |
| `PreviewTests/Sources/` | `SelectPreviewTests`: свой snapshot-харнесс + сгенерированные тесты |
| `UITests/Sources/` | `SelectUITests` (XCUITest) и эталоны в `__Snapshots__` |
| `E2ETests/Sources/` | `SelectE2ETests` (XCUITest): 7 сценариев настоящего приложения на стенде, без моков |
| `AccessibilityTests/Sources/` | сгенерированный `extension AccessibilityTests` с превью Select |
| `upstream-exceptions.yml` | реестр правок upstream с бюджетом строк |
| `replaced-views.yml` | заменённые upstream-View → `SelectReplacedViews.expectedTypes`, `drift-report` |
| `Tools/` | `bootstrap.sh`, `test.sh`, `sync-upstream.sh`, `sync-contract.sh`, конфиги Sourcery/SwiftGen, пакет проверок `Package.swift` |
| `Sync/` | отчёты синков `<tag>.md` |
| `FINDINGS.md` | находки тестирования: таблица со статусами, разбор каждой. Нашёл баг — запиши туда |
| `Docs/` | спайки, дизайн-документы; `testflight.md` — выпуск в TestFlight; `figma-coverage.md` — кадр Figma → View → превью → статус сверки (AC-C1); копия контракта сервера `backend-api.yaml` + `backend-api.lock` |
| `TestEnv/` | стенд e2e: `docker-compose.yml` (стенд из `$SELECT_SERVER_DIR`), копия `test-api.yaml` (маршруты `/test/*`) |
| `DesignSystem/tokens.json` | токены из Figma (переменные, текстовые стили, тени) → `generate-tokens` → `Generated/App/SelectTokens.swift` + `SelectColors.xcassets` |
| `Tools/LintFixtures/View/` | фикстура правил токенов SwiftLint (не компилируется) |
| `DesignSystem/icons.txt` | иконки Phosphor → `Tools/fetch-icons.sh` → `Resources/SelectIcons.xcassets`, лицензия — `Resources/Licenses/` |
| `Sources/App/DesignSystem/View/` | компоненты дизайн-системы; список, узлы Figma и отличия — `Docs/design-system.md` |

## Сборка

- Проект генерирует только `Tools/bootstrap.sh`. Обычный `xcodegen` из корня собирает «голый» Element X без нашего кода — ошибки компиляции не будет.
- `ElementX.xcodeproj/**` — артефакт: в git совпадает с upstream, изменения обёртки **никогда не коммитим**.
- `bootstrap.sh` — генерация + git-хуки: `core.hooksPath .githooks`, блоки в `~/.local/elementx_local_dev/{pre-push,post-checkout,post-merge}` (pre-push → `test.sh fork`, остальные → `bootstrap.sh generate`). Чужое содержимое этих скриптов не трогает. Блок дописывается в конец: если в вашем личном `pre-push` раньше стоит `exit`, проверка не выполнится.
- `bootstrap.sh generate` — только генерация.
- `bootstrap.sh reset` — вернуть проект к upstream-состоянию (restore + удаление наших untracked-схем).
- `bootstrap.sh git <args>` — `pull`/`switch`/`merge` при грязном проекте: reset → `git <args>` → перегенерация.
- XcodeGen пишет пути тест-планов в схемах относительно корневого spec, поэтому `bootstrap.sh` генерирует через временный шим в корне репозитория (`.select-xcodegen.yml`, удаляется сразу), который включает `Select/project.yml`.
- Обёртка отключает build phase для `.md` (локальные вложенные `AGENTS.md` иначе попадают в Resources) и `.plist` (upstream `ElementX/SupportingFiles/Info.plist` остаётся в sources; `INFOPLIST_FILE` — наша копия с добавленными ключами, upstream-файл не переписывается).
- Права подписи приложения и NSE — `entitlements:REPLACE` в `project.yml`: обычное слияние дописало бы домены и группы Element. Новое право upstream само не появится — сверять после синка.
- Иконка — `Resources/SelectAppIcon.icon` (Icon Composer, логотип из Figma). TestFlight, export compliance, фильтрация уведомлений — `Docs/testflight.md`.
- Только iPhone и портрет (решение 2026-12-24): `TARGETED_DEVICE_FAMILY` и `UISupportedInterfaceOrientations` в `project.yml`, плюс `AppDelegate` (его ответ важнее `Info.plist`).
- Языки, тексты разрешений и `PrivacyInfo.xcprivacy` приложения — `SupportingFiles/ElementX/`; фаза сборки `Tools/localize-app.sh` кладёт их поверх файлов Element и убирает из приложения все `.lproj`, кроме en и ru. Новое право с `…UsageDescription` — добавить текст в оба `InfoPlist.strings`, `SelectBrandingTests` это проверяет.
- Enhanced Security — `Docs/enhanced-security.md`.
- `PRODUCT_NAME` = `Select`, но `PRODUCT_MODULE_NAME` = `ElementX` (`@testable import ElementX`); наши тестовые таргеты задают `TEST_HOST` на `$(APP_NAME).app`. Upstream-тесты в проекте обёртки не запускаем — для них `test.sh upstream`.
- Новых SPM-пакетов в приложении нет (v1): upstream `Package.resolved` остаётся валидным.

## Отступления от корневого AGENTS.md

- **Строки:** `SL10n` из `Resources/*/Select.strings`, не `Untranslated.strings` и не Localazy. Таблица названа `Select`, а не `Localizable`, иначе файл совпадёт по имени с upstream в бандле.
- **Заголовок файла:** `Copyright 2026 Select`, `SPDX-License-Identifier: AGPL-3.0-only` (лицензия — решение юриста до релиза).
- **Snapshot-харнесс** `PreviewTests/Sources/SelectPreviewTests.swift` — урезанная копия upstream `PreviewTests`: SnapshotTesting кладёт эталоны рядом с файлом, который вызывает `verifySnapshot`, и upstream-хелпер писал бы наши эталоны в `PreviewTests/Sources/__Snapshots__`. Варианты: light, dark, accessibility XL; отсутствующий эталон — падение (`.never`), запись — `RECORD_FAILURES=true`. Экран рисуется 402 × 874, как кадры Figma, с безопасной зоной 56 сверху и 32 снизу; более высокий кадр — `.previewLayout(.fixed(width: 402, height: …))` у превью. Каждый вариант — новое значение превью в новом окне с нужной темой и размером шрифта (размер — и в traits, и в среде): `NavigationStack` из того же значения держит traits первого снимка, а смена размера на открытом экране не перестраивает строки, которые читают его в замыкании. Окно привязано к сцене, иначе под скрытой панелью остаётся место для крупного заголовка.
- **Эталоны снимков** — Git LFS через вложенный `Select/.gitattributes`; корневой `.gitattributes` не трогаем.

## Дизайн-система

- Токены: `Color.select.*`, `Spacing.s2…s32`, `Radius.*`, `Font.select.*` (SF Pro + Dynamic Type), `SelectShadow.*`. Править `DesignSystem/tokens.json`, затем `swift run --package-path Select/Tools generate-tokens`; `test.sh fast` проверяет `--check`.
- В `Select/Sources/**/View/` литеральные цвета, отступы, радиусы и шрифты запрещены (`Select/.swiftlint.yml`, правила `select_literal_*`, AC-C2). Цвета и шрифты Compound во View тоже. Размеры элементов (`frame`) — не токены, литералы допустимы.
- Компоненты (25 из Figma, `Sources/App/DesignSystem/View/`, префикс `Select`): экраны собираются из них. Таблица «Figma-узел → тип → превью», отличия от Figma и вопросы дизайнеру — `Docs/design-system.md`; новый компонент или отличие — строка там же.
- Иконки: новая иконка — имя Phosphor в `DesignSystem/icons.txt` (другое начертание — суффикс `-fill`, `-bold`), `Tools/fetch-icons.sh`, `case` в `SelectIcon`; `test.sh fast` сверяет каталог со списком, unit-тест — `SelectIcon` со списком.
- Иконки таб-бара — `SelectIcon.uiImage(size: 24)`: системный таб-бар берёт размер картинки, а SVG Phosphor без `width` — 256 pt.
- Превью компонентов — `.previewLayout(.sizeThatFits)`, иначе снимок во весь экран. Капсулы — `Capsule(style: .circular)`: у `.continuous` обводка рисуется с артефактами.
- Тема поверх Compound: `SelectTheme.apply()` из `setUp()` подменяет цвета Compound (SwiftUI и UIKit) цветами Select, чтобы незаменённые upstream-экраны выглядели в стиле Select. Таблица — `DesignSystem/compound-mapping.md`.
- Фикстуры `Tools/LintFixtures/View/**`: строка с `// violation: <правило>` должна сработать ровно этим правилом — `test.sh fast` сверяет. Тени тоже из токенов (`selectShadow(SelectShadow.*)`), `radius:` литералом запрещён.

## Хуки и замена экранов

- Регистрация — одна функция `SelectHooks.register(on:dependencies:)`. Её вызывает `AppHooks.setUp()` (witness, `Sources/Shared/AppHooks+Select.swift`) с живыми зависимостями и корни тестов — с моками.
- Замена View: строка `.screenOverridable()` в `toPresentable()` координатора + запись в `replaced-views.yml` + фабрика в `SelectScreenViewHook`. `SelectReplacedViews.swift` генерирует `generate-replaced-views`; в DEBUG отсутствие замены у ожидаемого типа — `assertionFailure`.
- Каталог экрана: `Sources/App/Screens/<UpstreamType>/` — id в матрице тестов = имя upstream-типа.
- Скрывать от VoiceOver по условию — только `.accessibilityHidden(true, isEnabled: условие)`: `.accessibilityHidden(false)` на родителе раскрывает скрытые значки внутри.
- Модели заменённого экрана создавай внутри `SelectModelOwner { … } content: { … }`: навигация вызывает фабрику при каждом своём обновлении.
- Свои данные — `SelectRuntime` (заполняет наш `RootFlowHook`).
- Свои экраны: `Sources/App/Screens/Select<Name>Screen/` — `Models`, `ViewModel` (`StateStoreViewModelV2`), `Coordinator`, `View/`; файла `ViewModelProtocol` нет. `viewModel` координатора не `private`: флоу-тесты ведут экран через него. Флоу — `Sources/App/Flows/`.
- Вход: `AuthenticationFlowHook` (upstream-style, §3.1 плана) → `SelectAuthenticationFlowCoordinator`: номер → код из WhatsApp → JWT (`AuthenticationService.login(customLogin:homeserver:)`) или регистрация. Ссылки на правила и поддержку — `SelectLinks(serverName:)`.
- Крупный шрифт: закреплённые внизу кнопки уходят в конец прокрутки — `SelectTextSizeGate`. `dynamicTypeSize` читать в маленьком вложенном View: экран вне `NavigationStack` может остаться с размером, с которым создан.
- Кнопки экранов на всю ширину — `.buttonStyle(.select(fillsWidth: true))`.
- Регистрация: «Кто вы?» → профиль → `registration/complete` → JWT. Черновик (токен, роль) — `SelectRegistrationStoreProtocol` (keychain, в тестах — в памяти); фото ждёт сессии в файле `SelectPendingAvatar` и загружается из `SelectRootFlowHook`.
- «Доступ к контактам» — один раз после регистрации, поверх «Чатов», когда ключ уже создан и его экран закрыт (`SelectContactsAccessModel`); до ответа ждёт в `SelectPendingContactsAccess`. Обычный вход его не показывает.
- Замена upstream-View с логикой: логика — в Select-VM вне `View/` (покрытие), View-замена только связывает её с upstream-контекстом (пример: `EncryptionResetPasswordScreen` → `SelectReauthCodeScreen`, reauth-код уходит в upstream `password`).
- Неотправленное своё сообщение — «Не отправлено · Подробнее» под пузырём (`SelectNotSentButton`) → upstream `.itemSendInfoTapped`: повторить, удалить или решить, что делать с неподтверждённым устройством.
- «Написать лично» — под последним сообщением серии любого собеседника в группе и в меню его сообщения, при любой роли (решение пользователя 2026-12-17, AC-C10). Метка — по уровню прав в группе, затем по роли платформы: Менеджер (`SelectSenderRoles`, `GET /roles` пачками).
- Имя и фото человека, которого backend отдаёт только ником или ID, — `SelectSessionContext.userProfiles` (`SelectUserProfiles`: Matrix-профиль, один запрос на человека за сессию): `load(_:)`, потом `name(of:)`; нет имени — показывай ник.
- Причина отказа или исключения уходит на сервер кодом и комментарием, `[city] текст` (`SelectModerationReason`), и показывается на языке читателя. Контракт о кодах не знает: `reason` — свободная строка.
- Аналитики нет: `SelectRootFlowHook` ставит `.optedOut` на каждую сессию, запрос upstream не показывается.
- Гейт обязательного ключа — `selectRecoveryGate(_:perform:)` на заменённых экранах; таб-бар прячется через `setTabBarHidden` у контроллера вкладок (спайк `Docs/spikes/p4.1c.md`).
- Ключ восстановления — существующий upstream `RecoveryKeyScreenHook` через наш `SelectUserSessionHook` (upstream-VM, наш View).

## Контракт сервера

- Источник — `select-server/contract/` (сервер владеет контрактом). У нас копии: `Docs/backend-api.yaml`, `TestEnv/test-api.yaml` и `Docs/backend-api.lock` (версия + sha256 обоих, формат `shasum -a 256`, пишет сервер). `internal-api.yaml` не копируем.
- Копии руками не правим. Обновление — `Tools/sync-contract.sh <тег select-server>` (без тега — рабочее дерево сервера). Сервер ищется в `$SELECT_SERVER_DIR`, по умолчанию `../select-server`.
- `test.sh fast`: `sync-contract.sh --verify` (копии совпадают с lock, иначе ≠ 0, AC-S1) и `--check` (только предупреждение, если копия отстала от `$SELECT_SERVER_DIR`).
- После `sync-contract.sh` — `swift run --package-path Select/Tools generate-contract-examples`: операции и `examples` контракта → `Generated/App/SelectContractExamples.swift` (`SelectContract`; YAML-парсера в приложении нет, Yams только в `Select/Tools`). `test.sh fast` проверяет актуальность (`--check`).

## Клиент backend

- `SelectAPIClient` (`Sources/App/Services/SelectAPI/`): `URLSession` + `Codable`, без SPM-пакетов. Методы возвращают `Result<_, SelectAPIError>`; ошибка контракта — `.server(SelectAPIServerError)` с `code`, `field`, `retryAfter` (тело или `Retry-After`), незнакомый код — `.unknown`.
- Авторизация — Matrix access token (`Bearer`); операции с `security: []` (вход, регистрация, `GET /cities`) идут без него. Токен берётся из keychain сессий на каждый запрос (`SelectAPIClientFactory.live`).
- Адрес backend — `SelectServiceDiscovery`: `https://$(SELECT_SERVER_NAME)/.well-known/matrix/client`, ключ `io.select.api.base_url`, кэш на время жизни приложения; ошибка — `.serverUnavailable`.
- Клиенты строит `SelectAPIClientFactory` из `SelectDependencies`: на сессию — в `SelectSessionContext.apiClient` (заполняет `SelectRootFlowHook`), без пользователя — для входа. В тестах — `.mock(SelectAPIClientMock(…))`.
- Новая операция контракта: `case` в `SelectAPIOperation` (raw value = `operationId`), метод в `SelectAPIClientProtocol`/`SelectAPIClient`, вызов в `SelectAPIClientContractTests.invoke`. Не нужна клиенту — строка с причиной в `Docs/contract-exclusions.txt`. Контрактные тесты (AC-S2) падают, если операция контракта нигде не учтена, метод/путь/авторизация расходятся с YAML, пример ответа не проходит через клиент или тело запроса не совпадает с примером.
- JSON-ключи — имена свойств с `ID` → `Id` (`SelectAPICoding`), даты — ISO 8601 (с долями секунды или без), `format: date` — `SelectCalendarDate`.
- Мок: `SelectAPIClientMock(.existingUser | .newUser | .otpRateLimited | .notOnWhatsApp | .blocked | .rejoinCooldown)` (`Sources/App/Testing/`); каждый ответ — пример контракта (`SelectContract.response`/`.error`). Новый сценарий — `case` там же и тест в `SelectAPIClientMockTests`.

## Синк с upstream

`Tools/sync-upstream.sh <release-тег>`: ветка `sync/<tag>`, `merge --no-commit`, `conflict-check` (конфликт — только в `hook_lines`), `check-upstream-edits --index`, `drift-report`, `bootstrap.sh generate`, `test.sh fast`. Отчёт — `Sync/<tag>.md`. Коммит мержа делает человек.

## Тесты

Одна точка входа — `Tools/test.sh` (CI необязателен; принудительность — pre-push и `select-release.yml`).

| Уровень | Что | Когда |
|---|---|---|
| `fast` | lock контракта, `SelectUnitTests` (+ отчёт покрытия), `SelectPreviewTests`, `swift test` пакета проверок, SwiftLint, SwiftFormat, `check-test-matrix`, `figma-coverage-check`, свежесть тега | гейт каждого шага |
| `ui [--scenario X]` | `SelectUITests` (1 повтор) + `SelectAccessibilityTests` | гейт подфазы P4.x; в PR экрана — `--scenario` |
| `fork [--strict]` | `check-upstream-edits`, генераты upstream не изменены (AC-F7), свежесть тега (AC-F6) | pre-push, после синка |
| `upstream` | upstream-проект без Select и бренда: `tools ci unit-tests` + `UITests/AppLockTests`; потом проект Select возвращается | после синка |
| `e2e` | `seed.py`, симулятор с CA стенда, `SelectE2ETests`; без стенда — «стенд не поднят», код ≠ 0 | перед релизом |
| `all [--with-e2e]` | всё выше, матрица и кадры Figma `--strict` | перед релизом |

- Замер 2026-12-14 (Mac, 10 ядер, 24 ГБ; сборка в основном инкрементальная): `fast` — 8 мин (477 с), `ui` — 5 мин (293 с), `upstream` — 17,5 мин (1054 с, включая пересборку upstream-проекта; после него `bootstrap.sh generate` возвращает проект Select, и следующая сборка Select снова полная), `fork` — 3 с.
- `--record` пишет эталоны (`RECORD_FAILURES=true`); без него отсутствующий эталон — падение. `--coverage` — покрытие по файлам. Порог покрытия 80% обязателен с P3.2 (`Tests/coverage.yml`, `enforce: true`).
- Устройства: unit и превью — iPhone SE (3rd generation), UI и accessibility — iPhone 17; iOS 27.2. `test.sh` создаёт симуляторы сам.
- Корень тестов: `Application.init` спрашивает `AppHooks().makeTestsAppCoordinator(appDelegate:)` (upstream-style `TestsAppCoordinatorHook.swift`). `UI_TESTS_SCREEN=select:<scenario>` → `SelectUITestsAppCoordinator` на настоящем `RootFlowCoordinator` с моками; Select-имя превью в `ACCESSIBILITY_VIEW` → `SelectAccessibilityTestsAppCoordinator`. Остальное — путь upstream; в Release — всегда upstream.
- Бэкенд сценария — `SelectUITestsAppCoordinator.makeAPIClient(for:)`: `SelectAPIClientMock(.existingUser)` плюс замыкания сценария. Корневые сценарии входа стартуют с `handleAppRoute(.authentication)`; JWT-вход подменяет сессию заполненным `UserSessionMock` через `addNewSessionClosure`.
- UI-тесты печатают номер по одной цифре (`typeSlowly`): поле переформатирует номер после каждой цифры, быстрый `typeText` теряет символы. Экраны с тикающим таймером проверяются элементами, без снимка.
- `ImageRenderer` харнесса перед освобождением рисует пустой View: освобождённый с экраном внутри, он снимает `onAppear`/фокус вне обновления, и SwiftUI падает (`no current update to enqueue action to`). Backend в UI-тестах — `SelectAPIClientMock(.existingUser)`. Тему Select корни UI и accessibility-тестов и `SelectPreviewTests` применяют сами (`SelectTheme.apply()`).
- `setUp()` в хостах тестов не вызывается: тема и замены Select не попадают в upstream-тесты. Тест, вызвавший `setUp()` или корень тестов, сбрасывает `ScreenViewHooks.reset()` и `SelectTheme.reset()`.
- Кадр Figma: строка в `Docs/figma-coverage.md`. Кадр без превью (системный лист) — по эталону UI-теста, в колонке превью `UI: <тест>-<шаг>`. `done` — только после сверки снимка с кадром отдельным проходом: снимок сравнивает экран с нашим же кодом, а не с макетом. Превью кадра — с его текстами и данными; состояния, которого нет в приложении, в превью не рисуем — причина в таблице.
- Новый экран: строка в `Tests/test-matrix.yml` (`unit`/`previews`/`ui` или `n/a: <причина>`). Новый обязательный сценарий: `case` в `SelectUITestsScenario`, `test<Scenario>` в `UITests/Sources`, строка в `required_scenarios`.
- Самопроверка `test.sh` (AC-T1): `swift test --package-path Select/Tools` (fork/upstream/e2e на фикстурах); `TEST_RUNNER_SELECT_TEST_SELFCHECK=1 test.sh fast` и `… ui --scenario selfCheck` должны упасть.

## e2e-стенд

Стенд — серверный `deploy/compose.e2e.yml` из `$SELECT_SERVER_DIR` (по умолчанию `../select-server`; для compose — абсолютный путь). Инструкция сервера — его `docs/e2e-stand.md`.

1. Один раз: `127.0.0.1 select.test matrix.select.test api.select.test rtc.select.test` в `/etc/hosts` (sudo).
2. `docker compose -f Select/TestEnv/docker-compose.yml up -d --build --wait`; снести с данными — `… --profile seed down -v`.
3. `Tools/test.sh e2e`: проверяет имена и ответы стенда, запускает `seed.py --post-manager-message`, готовит свой симулятор «Select e2e iPhone 17» (удаляет приложение и keychain, ставит CA) и гоняет сценарии.

- Приложение играет одного человека. Остальные — `SelectStand` (HTTP: вход, одобрение, проверка на сервере) и `SelectStandPeer` (клиент SDK с крипто-устройством: его сообщения приложение расшифровывает).
- Данные seed раннер получает в `SELECT_E2E_SEED`, поэтому из Xcode (`⌘U`) сценарии не запускаются.
- Каждый сценарий стартует с `RESET_APP_SETTINGS=true` (upstream: сброс сессий и настроек). Кроме засеянных `user` и `model`, все входят новыми номерами.
- Повторный прогон на том же стенде работает: у засеянных пользователей уже есть ключи, и онбординг сбрасывает их кодом. AC-T6 — на чистом стенде.
- После сброса ключей со старым незавершённым сеансом SDK не отправляет сообщения, пока пользователь не решит, что делать с устройством (`VerifiedUserHasUnsignedDevice`). `testDirectMessage` поэтому сначала завершает старые сеансы пользователя.
- Замер 2026-12-16 на чистом стенде: 8 мин вместе со сборкой.
- Элементы на листах и алертах — `tapWhenSettled()`: нажатие во время анимации промахивается.

## Ветки

- `main` — продукт (от релизного тега `release/*`), `develop` — зеркало upstream, remote `upstream` = element-hq.
- Ветки фич — от `main`: в `develop` нет нашего кода, а синк идёт по релизным тегам, не по `develop`.
- Коммиты и push — только по явной просьбе владельца.

## Предусловия

Xcode 27, рантайм iOS 27.2, `xcodegen`, `sourcery`, `swiftgen`, `swiftformat`, `swiftlint`, `xcbeautify`, `git-lfs`; Docker — для e2e.
