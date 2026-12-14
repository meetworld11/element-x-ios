# Дизайн-система Select в коде

Источник — Figma `0U6KSthvVtZ45am98dYjwG`, страница «Дизайн-система» (`2010:3`). Токены: `Select/DesignSystem/tokens.json` → `swift run --package-path Select/Tools generate-tokens` → `Select/Generated/App/SelectTokens.swift` + `SelectColors.xcassets`. Тема поверх Compound — `Select/DesignSystem/compound-mapping.md`. Иконки — Phosphor Regular (MIT): список `Select/DesignSystem/icons.txt` → `Select/Tools/fetch-icons.sh` → `Select/Resources/SelectIcons.xcassets`, в коде `SelectIcon`.

Правила для View (`Select/Sources/**/View/`, проверяет SwiftLint, фикстура — `Select/Tools/LintFixtures/View`):
- цвета — только `Color.select.*`; отступы — `Spacing.*`; радиусы — `Radius.*`; шрифты — `Font.select.*` (SF Pro, Dynamic Type);
- размеры элементов из Figma (высота кнопки 52, аватар 44 и т. п.) — литералы в `frame`, это не токены;
- значения Figma вне сетки токенов заменены ближайшим токеном — список ниже, вопрос дизайнеру.

## Компоненты

| Figma | Узел | Swift | Превью |
|---|---|---|---|
| Avatar | `2010:9` | `SelectAvatar` | `SelectAvatar_Previews` |
| Counter | `2010:10` | `SelectCounter` | `SelectCounter_Previews` |
| Role badge | `2010:20` | `SelectRoleBadge` | `SelectRoleBadge_Previews` |
| Button | `2011:42` | `SelectButtonStyle` (`.buttonStyle(.select(…))`; на всю ширину — `fillsWidth: true`) | `SelectButtonStyle_Previews` |
| Toggle | `2010:25` | `.toggleStyle(.selectSwitch)` | `SelectToggleStyle_Previews` |
| Radio | `2010:29` | `SelectRadioMark` | `SelectToggleStyle_Previews` |
| Checkbox | `2010:34` | `SelectCheckmark`, `.toggleStyle(.selectCheckbox)` | `SelectToggleStyle_Previews` |
| Text field | `2011:53` | `SelectTextField`, `.selectInputField(isFocused:hasError:)` | `SelectTextField_Previews` |
| Search field | `2011:54` | `SelectSearchField` | `SelectSearchField_Previews` |
| List row | `2012:41` | `SelectListRow` | `SelectListRow_Previews` |
| Section header | `2012:42` | `SelectSectionHeader` | `SelectSectionHeader_Previews` |
| Warning banner | `2012:44` | `SelectWarningBanner` | `SelectWarningBanner_Previews` |
| Encryption notice | `2012:51` | `SelectEncryptionNotice` | `SelectEncryptionNotice_Previews` |
| Message bubble | `2014:32` | `SelectMessageBubble` (текст или любое содержимое) | `SelectMessageBubble_Previews` |
| Reaction pill | `2014:39` | `SelectReactionPill` | `SelectReactionPill_Previews` |
| Write privately | `2014:40` | `SelectWritePrivatelyButton` | `SelectWritePrivatelyButton_Previews` |
| Composer | `2014:68` | `SelectComposer` | `SelectComposer_Previews` |
| Chat row | `2015:44` | `SelectChatRow` | `SelectChatRow_Previews` |
| Group card | `2015:85` | `SelectGroupCard` | `SelectGroupCard_Previews` |
| Empty state | `2016:109` | `SelectEmptyState` | `SelectEmptyState_Previews` |
| Navigation bar | `2016:31` | `SelectNavigationBar` (`.largeTitle`, `.back`, `.chat`) | `SelectNavigationBar_Previews` |
| Tab bar | `2016:88` | `SelectTabBar` | `SelectTabBar_Previews` |
| Toast | `2016:89` | `SelectToast` | `SelectToast_Previews` |
| Alert | `2016:93` | `SelectAlert` | `SelectAlert_Previews` |
| Bottom sheet | `2016:101` | `SelectBottomSheet` | `SelectBottomSheet_Previews` |
| — (статус-экраны 1:2240, 2041:2) | — | `SelectStatusLayout`: иконка в круге, заголовок, текст, кнопки внизу, ссылка на правила | `SelectStatusLayout_Previews` |

## Отличия от Figma

| Компонент | В Figma | В коде | Почему |
|---|---|---|---|
| Avatar | фото | фото или инициалы на `bg/secondary` | инициалы — запасной вид без фото, в Figma не нарисован |
| Counter | отступ 6 pt | `Spacing.s4` | 6 вне сетки токенов |
| Role badge | отступы 10 × 3 pt | `Spacing.s8` × `Spacing.s4` | вне сетки токенов; высота 26 вместо 24 |
| Button, Loading | SVG-спиннер 18 pt | системный `ProgressView` цвета текста | индикатор загрузки, а не рисунок |
| Button | ширина по тексту | ширина по тексту; на всю ширину — `.frame(maxWidth: .infinity)` у подписи | как в Figma, растягивает экран |
| Toggle | 51 × 31 pt, выключенный трек `border/divider` | системный переключатель iOS 27 (другие размеры и трек) | нативный контрол, включённый — `accent` |
| Text field, Error | отступ до текста ошибки 6 pt | `Spacing.s4` | вне сетки токенов |
| List row | иконка `bell` во всех вариантах | иконка — параметр, нужна только для примера | иконку выбирает экран |
| Encryption notice | отступ 12 × 6 pt; в открытой группе «без шифрования» | `Spacing.s12` × `Spacing.s4`; текст передаёт экран | 6 вне сетки; открытые группы тоже E2EE (решение 2026-12-13) |
| Message bubble, Reaction pill | отступ 6 pt между именем и меткой, эмодзи и числом | `Spacing.s4` | вне сетки токенов |
| Message bubble | содержимое — текст | содержимое — любой View | на нём строится запасной пузырь для ненарисованных типов (AC-C3, P4.3) |
| Composer | поле в одну строку | поле растёт до 5 строк | длинные сообщения |
| Chat row | зазор 2 pt между строками | `Spacing.s4` | вне сетки токенов |
| Group card | зазор 6 pt; Rejected — кнопка с прозрачностью 60 % | `Spacing.s4`; Rejected — недоступная кнопка (40 %) | вне сетки; одно правило недоступности для всех кнопок |
| Group card | строка «Открытая · 402 участника» | готовая строка от экрана | склонение числа участников делает экран |
| Navigation bar, Large title | высота 104 pt вместе со статус-баром | отступ сверху `Spacing.s32`, снизу `Spacing.s8` | статус-бар даёт safe area экрана |
| Tab bar | иконки без имён в слоях | Phosphor: Чаты — `chats-circle`, Группы — `house-line`, Управление — `squares-four`, Настройки — `sun`; Мои группы — `archive` | первые четыре совпадают с Figma; для «Мои группы» (ящик) точного имени Phosphor не нашлось |
| Tab bar, Admin | «Мои группы» со счётчиком заявок (в описании) | счётчик на иконке вкладки | в кадре счётчик не нарисован |
| Alert | системный алерт | `SelectAlert` для своего оверлея; экраны пока показывают ошибки через `AlertInfo` (системный алерт с акцентом темы) | правило upstream: ошибки — `AlertInfo` во ViewModel |
| Bottom sheet | лист с затемнением | содержимое листа; затемнение `overlay/scrim` и показ — у экрана | лист показывается системным `.sheet` или оверлеем экрана |

## Вопросы дизайнеру

- Тёмная тема: `border/divider` = `bg/card` = #17251F, поэтому на карточках не видны разделители строк, рамка пустой радиокнопки и чекбокса, рамка реакции и «ручка» нижнего листа. Нужен отдельный тёмный цвет разделителя.
- Иконка вкладки «Мои группы»: в Figma ящик без имени Phosphor, в коде временно `archive`. Нужно имя иконки Phosphor.
- Вкладка «Настройки» — иконка `sun`: так в Figma; проверить, не нужна ли `gear-six`.
