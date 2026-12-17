# Тема Select поверх Compound

`SelectTheme.apply()` (`Select/Sources/App/DesignSystem/SelectTheme.swift`) подменяет цвета Compound через `Color.compound.override` и `UIColor.compound.override`. Так upstream-экраны, которые мы ещё не заменили, и upstream-компоненты внутри наших экранов получают цвета Select.

Кто вызывает:
- приложение — `AppHooks.setUp()` перед `SelectHooks.register` (только `IS_MAIN_APP`, главный поток);
- `SelectPreviewTests`, корни `SelectUITests` и `SelectAccessibilityTests` — сами, потому что хост тестов `setUp()` не вызывает;
- upstream-тесты темы не получают.

Наши View используют только `Color.select.*` (правило `select_literal_color`), таблица ниже нужна для upstream-кода.

| Compound | Select | Где в upstream |
|---|---|---|
| `bgCanvasDefault` | `bgScreen` | фон экранов и списков; в ленте чата цвет UIKit — `bgTimeline` (`selectTimelineBackground`) |
| `bgCanvasDefaultLevel1` | `bgCard` | листы, карточки |
| `bgSubtlePrimary` | `bgInput` | поля ввода, плашки |
| `bgSubtleSecondary`, `bgSubtleSecondaryLevel0` | `bgSecondary` | вторичный фон, ячейки |
| `bgActionPrimaryRest`, `…Hovered`, `…Pressed` | `accent` | основная кнопка |
| `bgAccentRest`, `…Hovered`, `…Pressed` | `accent` | переключатели, выбранные элементы |
| `bgCriticalPrimary`, `bgCriticalHovered` | `danger` | опасные кнопки |
| `textPrimary` | `textPrimary` | основной текст |
| `textActionPrimary` | `textPrimary`; в UIKit — `accent` | SwiftUI: подписи кнопок и пунктов меню; UIKit: оттенок окон (`WindowManager`) — выбранная вкладка, системные кнопки панелей и алертов |
| `textSecondary` | `textSecondary` | подписи |
| `textActionAccent`, `textLinkExternal` | `accent` | ссылки, текстовые кнопки |
| `textOnSolidPrimary` | `textOnAccent` | текст на основной кнопке |
| `textCriticalPrimary` | `danger` | ошибки |
| `iconPrimary` | `textPrimary` | иконки |
| `iconSecondary`, `iconTertiary` | `textSecondary` | вторичные иконки |
| `iconAccentPrimary`, `iconAccentTertiary` | `accent` | акцентные иконки |
| `iconOnSolidPrimary` | `textOnAccent` | иконки на основной кнопке |
| `iconCriticalPrimary` | `danger` | иконки ошибок |
| `borderFocused` | `accent` | фокус поля |
| `borderInteractiveSecondary` | `borderDivider` | рамки полей |
| `borderCriticalPrimary` | `danger` | рамка ошибки |
| `separatorPrimary`, `separatorSecondary` | `borderDivider` | разделители |

Невыбранные вкладки — `textSecondary` через `UITabBar.appearance().unselectedItemTintColor` (ставит `apply()`, снимает `reset()`).

Не подменяем: декоративные цвета аватаров (`bgDecorative*`, `textDecorative*`), бейджи, градиенты, `info`/`success`/`warning` — у Select для них нет токенов. Пузыри сообщений upstream (`_bgBubbleIncoming`, `_bgBubbleOutgoing`) не переопределяются через `override`: ленту рисуют наши View (P4.3).
