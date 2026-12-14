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
| Button | `2011:42` | `SelectButtonStyle` (`.buttonStyle(.select(…))`) | `SelectButtonStyle_Previews` |

## Отличия от Figma

| Компонент | В Figma | В коде | Почему |
|---|---|---|---|
| Avatar | фото | фото или инициалы на `bg/secondary` | инициалы — запасной вид без фото, в Figma не нарисован |
| Counter | отступ 6 pt | `Spacing.s4` | 6 вне сетки токенов |
| Role badge | отступы 10 × 3 pt | `Spacing.s8` × `Spacing.s4` | вне сетки токенов; высота 26 вместо 24 |
| Button, Loading | SVG-спиннер 18 pt | системный `ProgressView` цвета текста | индикатор загрузки, а не рисунок |
| Button | ширина по тексту | ширина по тексту; на всю ширину — `.frame(maxWidth: .infinity)` у подписи | как в Figma, растягивает экран |
