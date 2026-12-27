# Дизайн-система Select в коде

Источник — Figma `0U6KSthvVtZ45am98dYjwG`, страница «Дизайн-система» (`2010:3`). Токены: `Select/DesignSystem/tokens.json` → `swift run --package-path Select/Tools generate-tokens` → `Select/Generated/App/SelectTokens.swift` + `SelectColors.xcassets`. Тема поверх Compound — `Select/DesignSystem/compound-mapping.md`. Иконки — Phosphor (MIT), начертание Regular, другие — по суффиксу имени (`-fill`, `-bold`): список `Select/DesignSystem/icons.txt` → `Select/Tools/fetch-icons.sh` → `Select/Resources/SelectIcons.xcassets`, в коде `SelectIcon`.

Правила для View (`Select/Sources/**/View/`, проверяет SwiftLint, фикстура — `Select/Tools/LintFixtures/View`):
- цвета — только `Color.select.*`; отступы — `Spacing.*`; радиусы — `Radius.*`; шрифты — `Font.select.*` (SF Pro, Dynamic Type);
- размеры элементов из Figma (высота кнопки 52, аватар 44 и т. п.) — литералы в `frame`, это не токены;
- значения Figma вне сетки токенов заменены ближайшим токеном — список ниже, вопрос дизайнеру.

## Компоненты

| Figma | Узел | Swift | Превью |
|---|---|---|---|
| Avatar | `2010:9` | `SelectAvatar`: размеры `.reply` 32, `.header` 40, `.list` 44, `.userList` 48, `.chatList` 56, `.settings` 64, `.profile` 112; человек — круг, группа — `isGroup: true`; цвет инициалов — `SelectTint.of(имя)` | `SelectAvatar_Previews` |
| Counter | `2010:10` | `SelectCounter`; ноль — серый | `SelectCounter_Previews` |
| Role badge | `2010:20` | `SelectRoleBadge` | `SelectRoleBadge_Previews` |
| Button | `2011:42` | `SelectButtonStyle` (`.buttonStyle(.select(…))`; на всю ширину — `fillsWidth: true`; размеры `.regular` 52, `.medium` 48, `.compact` 44, `.capsule` 36; без фона — `.text`, `.dangerText`, 600 вместо 500 — `isEmphasized`; другой боковой отступ — `horizontalPadding`; неактивная — серая; ряд кнопок — `SelectButtonRow`) | `SelectButtonStyle_Previews` |
| Toggle | `2010:25` | `.toggleStyle(.selectSwitch)` | `SelectToggleStyle_Previews` |
| Radio | `2010:29` | `SelectRadioMark`: галочка у выбранного, у остальных пусто | `SelectToggleStyle_Previews` |
| Checkbox | `2010:34` | не используется: согласия — системные переключатели, выбор — `SelectRadioMark` | — |
| Text field | `2011:53` | `.selectInputField(isFocused:hasError:)`, высота 56 — номер телефона; в формах — `SelectFormField` | `SelectTextField_Previews` |
| Search field | `2011:54` | `SelectSearchField`: крестик очистки; высота 40, другая — `minHeight` | `SelectSearchField_Previews` |
| List row | `2012:41` | `SelectListRow`: иконка на цветной плитке (`tint`), вторая строка — `subtitle`; высота 52, другая — `minHeight` | `SelectListRow_Previews` |
| Section header | `2012:42` | `SelectSectionHeader` (`.caption`, `.captionEmphasis`, `.title`) | `SelectSectionHeader_Previews` |
| Warning banner | `2012:44` | `SelectWarningBanner`: `.bar` под шапкой чата (1:689), `.card` в тексте экрана (1:110), `.callout(title:icon:)` (1:2802) | `SelectWarningBanner_Previews` |
| Encryption notice | `2012:51` | `SelectEncryptionNotice` | `SelectEncryptionNotice_Previews` |
| Message bubble | `2014:32` | `SelectMessageBubble` (текст или любое содержимое; `status`, `isMedia`, `reactions`; время после последнего слова — `timePlacement: .inline` и `SelectTextWithTime`), цитата над содержимым — `SelectBubbleColumn`, имя и метка над ним — `SelectMessageSender`; предел ширины — `SelectTimelineMessage` | `SelectMessageBubble_Previews` |
| Reaction pill | `2014:39` | `SelectReactionPill`: в пузыре, на фото или под эмодзи без пузыря (`placement`) | `SelectReactionPill_Previews` |
| — (несколько реакций, 1:6792) | — | `SelectFlowLayout`: ряд с переносом на новую строку | `SelectFlowLayout_Previews` |
| — (строка карточки с иконкой, 1:2461, 1:2495) | — | `SelectIconNote`: на крупном шрифте текст под иконкой | `SelectIconNote_Previews` |
| — (найденное в имени чата, 1:4643) | — | `SelectHighlightedText`: плашка под совпадением | `SelectHighlightedText_Previews` |
| Write privately | `2014:40` | кнопки в ленте нет, пункт меню сообщения — `SelectMessageMenu` | — |
| — (меню сообщения) | — | `SelectMessageMenuView`: реакции, сообщение на своём месте и действия поверх размытого чата | `SelectMessageMenuView_Previews` |
| — (кто прочитал) | — | `SelectReadersSheet` | `SelectReadersSheet_Previews` |
| Composer | `2014:68` | `SelectComposerToolbar` (экран чата) из `SelectComposerButton(kind:)`, `SelectComposerNotice` (с кнопкой — `actionTitle`), `.selectComposerBar()` | `SelectComposer_Previews` |
| Chat row | `2015:44` | `SelectChatRow` (`groupType`, `isRead`, `showsDivider`) | `SelectChatRow_Previews` |
| Group card | `1:932` (кадр «Каталог групп»), `2015:85` | `SelectGroupCard` | `SelectGroupCard_Previews` |
| Empty state | `2016:109` | `SelectEmptyState`: круг 80 или 112 (`size`), «ничего не найдено» — `tone: .neutral`; по центру экрана — `.selectCenteredInScreen(heightShare:)` | `SelectEmptyState_Previews` |
| Navigation bar | `2016:31` | `SelectNavigationBar` (`.title` — с меню `menu`, `.back`, `.chat`) | `SelectNavigationBar_Previews` |
| Tab bar | `2016:88` | `SelectTabBar`; в приложении — системный таб-бар: иконки — `SelectHomeTabsHook`, цвета — `SelectTheme` | `SelectTabBar_Previews` |
| Toast | `2016:89` | `SelectToast` | `SelectToast_Previews` |
| Alert | `2016:93` | `SelectAlert` | `SelectAlert_Previews` |
| Bottom sheet | `2016:101` | `SelectBottomSheet`, показ — `.selectSheet(isPresented:)`, `.selectSheet(item:)`: высота по содержимому, другая — `height`; системный `.sheet` — только на весь экран, неполную высоту iOS 26+ рисует с зазорами; предупреждение — `icon`, по центру — `isCentered`; форма с «Отмена» и действием в шапке — `isForm`, `cancel`, `confirm` (`SelectSheetBar`) | `SelectBottomSheet_Previews` |
| — (карточка секции, 1:1252, 1:1161) | — | `.selectCard()`, строки с разделителем — `SelectCardRows`, линия — `SelectDivider` | `SelectCard_Previews` |
| — (переключатель разделов, 1:1148, 1:1116) | — | `SelectSegmentedControl`: плашка 40, в «Создании группы» 36 (`segmentHeight`) | `SelectSegmentedControl_Previews` |
| — (вложенный экран, 1:1311, 2004:208) | — | `SelectNestedScreen`, `.selectNavigationTitle()`, `SelectScreenTitle` (имя группы или человека), `.selectPlainNavigationBar()`, `.selectBottomBar { }`, `SelectHeaderButton` (начертание — `font`) | `SelectNestedScreen_Previews` |
| — (обложка группы, фото человека) | — | `SelectRemoteImage`: картинка по `mxc://`, без неё — инициалы | `SelectRemoteImage_Previews` |
| — (многострочное поле, 1:907, 1:4331) | — | `SelectTextArea`; с текстом 15 pt — `isCompact` | `SelectTextArea_Previews` |
| — (действия профиля, 1:843) | — | `SelectActionTile` | `SelectActionTile_Previews` |
| — (статус-экраны 1:2240, 2041:2) | — | `SelectStatusLayout`: иконка в круге, заголовок, текст, кнопки внизу, ссылка на правила | `SelectStatusLayout_Previews` |
| — (экраны с крупным заголовком 1:2314, 2041:58) | — | `SelectTitledLayout` (`topPadding`, `contentSpacing`, `horizontalPadding`), карточка выбора — `SelectOptionCard` | `SelectTitledLayout_Previews`, `SelectOptionCard_Previews` |
| — (код из WhatsApp 1:36, 2041:84) | — | `SelectCodeField` | `SelectCodeField_Previews` |
| — (иконка на подложке 1:2240, 1:2314) | — | `SelectIconBackdrop`: круг или скруглённый квадрат вдвое больше иконки, растёт со шрифтом | `SelectIconBackdrop_Previews` |
| — (плитка иконки, цвета аватаров) | — | `SelectIconTile`, `SelectTint` | `SelectTint_Previews` |
| — (фильтры) | — | `SelectChips`; города — `SelectCityChips` | `SelectChips_Previews`, `SelectCityChips_Previews` |
| — (строка формы) | — | `SelectFormField`: название слева, значение справа, ошибка под ними | `SelectFormField_Previews` |
| — (обложка группы до верхнего края) | — | `SelectGroupHero` | `SelectGroupHero_Previews` |
| — (стекло, вопрос «да/нет») | — | `.selectGlass(in:)` (в снимках — сплошная заливка), `.selectConfirmation(…)` — системный алерт | — |

## Редизайн 25.12.2026

Утверждён пользователем, важнее кадров Figma и таблицы отличий ниже:
- экраны с карточками — на `bg/grouped`, карточки без рамок, разделитель от текста;
- кнопки — капсулы; вторичная — оттенок `accent`, отказ — `.dangerSecondary`; неактивная основная — `accent` 40 %;
- люди — круглые аватары, группы — скруглённый квадрат (в капсуле шапки чата тоже круг), инициалы цветные;
- свой пузырь — `accent` с белым текстом; фото без рамки, время на снимке;
- одна зелёная кнопка отправки внутри поля; ответ и правка — в поле; баннеры чата — одинаковые стеклянные полосы;
- закреплённая шапка — `.selectTopBar(background:)`: список уходит под неё и растворяется; в чате лента так же уходит под шапку и поле ввода (`.selectTimelineUnderBars(_:)`);
- список упоминаний — сплошная карточка с линиями от текста, не стекло;
- вопросы «да/нет» — системные алерты, формы в шторках — «Отмена» и действие в шапке;
- системные строки ленты — без рода и про «группу» (`SelectSystemEventText`).

## Чат, 27.12.2026

Утверждён пользователем, важнее раздела выше и таблицы ниже:
- реакции, цитата и время — в пузыре; своя реакция залита; на фото реакции лежат на снимке;
- имя автора и цитата его сообщения — цвета его аватара (`SelectTint.of(имя).text`), метка роли — справа от имени;
- сообщения одной серии — через 2 pt, серии — через 12; все углы пузыря — 20 pt;
- «Написать лично» — только в меню сообщения; меню — `SelectMessageMenuView` в своём окне (`selectOverlayWindow`), клавиатура остаётся открытой, меню — над ней;
- ответ — ещё и свайпом сообщения вправо; у левого края свайп — «назад»;
- анимации чата — только из `SelectMotion`: касание, меню, реакции, поле ввода;
- голосовое — в одну строку, скорость видна у начатого, точка — у непрослушанного на этом iPhone (`SelectPlayedVoices`);
- запись голосового — нажатием, без удержания и замка;
- «Прочитали: N» — под последним своим сообщением в группе, по нажатию — список.

## Отличия от Figma

| Компонент | В Figma | В коде | Почему |
|---|---|---|---|
| Button, Loading | SVG-спиннер 18 pt | системный `ProgressView` цвета текста | индикатор загрузки, а не рисунок |
| Button | ширина по тексту | ширина по тексту; на всю ширину — `.frame(maxWidth: .infinity)` у подписи | как в Figma, растягивает экран |
| Toggle | 51 × 31 pt, выключенный трек `border/divider` | системный переключатель iOS 27 (другие размеры и трек) | нативный контрол, включённый — `accent` |
| Checkbox, Radio | пустая отметка — `border/divider` | `text/secondary` | контраст не меньше 3 |
| List row | иконка `bell` во всех вариантах | иконка — параметр, нужна только для примера | иконку выбирает экран |
| Encryption notice | в открытой группе «без шифрования» | текст передаёт экран | открытые группы тоже E2EE (решение 2026-12-13) |
| Message bubble | содержимое — текст | содержимое — любой View | на нём строится запасной пузырь для ненарисованных типов (AC-C3, P4.3) |
| Message bubble | ширина чужого пузыря в группе 267 или 271 | предел 271; в личном чате 289, свой в группе — 311 | кадры расходятся между собой; короткое сообщение — уже, по тексту |
| Button | у части кнопок 48 pt радиус 20 (1:2625, 1:2775, 1:3528); 50 pt в 1:3232, 1:3636; неактивная в 2041:150 — `accent` 40 % | 48 pt — радиус 24; 50 pt нет, ближайшая — 52; неактивная — `bg/secondary` и `text/secondary` | одно значение на размер, по большинству кадров; по умолчанию |
| Message bubble: время | в строке с длительностью голосового, в остальных — под текстом (1:6625) | `timePlacement`; с размера xxLarge — всегда отдельной строкой | на крупном шрифте не помещается |
| Message bubble: неотправленное (1:6316) | «Повторить» | строка «Не отправлено · Подробнее» | upstream повторяет отправку только через своё окно |
| Message bubble: эмодзи (1:6983) | около 48 pt | 34 pt, `titleLarge` | крупнее текстового стиля нет |
| Свайп в списке чатов (1:191, 1:3034, 1:4341, 1:5060) | как в iOS: отдельные скруглённые кнопки, «Без звука» — `text/secondary` с белым текстом | системные `.swipeActions` | решение 2026-12-24: форму, промежутки и белый текст задаёт система, макет обновлён под неё |
| Search field, тёмная тема | фон #17251F (1:332) | `bg/input` #1E2B25 | у поля ввода один цвет; в светлой теме совпадает |
| Tab bar, Composer | — | не растут на крупном шрифте | как системная панель вкладок и круглые кнопки фиксированного размера |
| Text field | фокус в кадрах не нарисован; рамка ячеек кода #D1D9D4 | фокус — `accent` 1.5 pt, как в компоненте; рамка — `border/divider` | цвета #D1D9D4 нет среди токенов |
| Empty state | заголовок 22, 26, 20 и 17 pt; круг `accent` 10 % или `bg/secondary` | 22 bold, для одного заголовка — 17 (`titleFont`); `bg/secondary` только у «ничего не найдено» | одно значение по большинству, 20 и 26 вне текстовых стилей |
| Bottom sheet | ручка 6 или 4 pt, отступ сверху 8 или 12; радиус 20, 24, 28, 32; заголовок 17–22 pt | ручка 6, отступ 8, радиус 34; заголовок 22 bold, другой — `titleFont` | кадры расходятся, взято одно значение |
| Title/Screen, Shadow/Small | 28 pt bold и тень 0/1/2–3 в кадрах без стиля | токены `titleScreen`, `SelectShadow.small` | встречаются на многих экранах, стиля в Figma нет |
| Group card | строка «Открытая · 402 участника» | готовая строка от экрана | склонение числа участников делает экран |
| Navigation bar, Title | статус-бар входит в высоту шапки | без статус-бара | его место даёт safe area экрана |
| Tab bar | «Группы» — арка, у выбранной вкладки — залитый круг (1:191, 1:915) | Phosphor `house-line` и `house-line-fill` | арки в Phosphor нет, круг похож на ошибку экспорта. Остальные совпадают: `chats-circle`, `storefront`, `squares-four`, `gear-six`, у выбранной — Fill |
| Tab bar, Admin | «Мои группы» со счётчиком заявок (в описании) | счётчик на иконке вкладки | в кадре счётчик не нарисован |
| Alert | системный алерт | `SelectAlert` для своего оверлея; экраны пока показывают ошибки через `AlertInfo` (системный алерт с акцентом темы) | правило upstream: ошибки — `AlertInfo` во ViewModel |
| Bottom sheet | лист с затемнением | `SelectBottomSheet` — содержимое; затемнение `overlay/scrim`, края и жесты — `.selectSheet` | системная шторка неполной высоты не прилегает к краям экрана |

## Вопросы дизайнеру

- Контраст в пузырях (норма 4,5): обновить переменные в Figma. `bubble/own-secondary`, светлая тема: #5E6B64 (3,91) → #4A5650 (5,38). Новая `bubble/own-accent` для ссылок в своём пузыре вместо `accent`: светлая #0B7A5C (3,72) → #07664D (4,88), тёмная #3DCB98 (3,91) → #5FDEB0 (4,82). Новая `bubble/own-danger` для времени неотправленного вместо `danger`: светлая #B3261E без изменений (4,58), тёмная #E5796F (2,80) → #F6BBB5 (4,87). Подложка скорости голосового: 15 % → 10 % цвета текста. Проверяет `SelectTokensTests`.
- Пустые радиокнопки и чекбоксы (норма 3): обводка в Figma `border/divider` (1,1–1,4), в коде — `text/secondary` (от 4,7). Обновить компоненты `Checkbox` и `Radio`.
- Тёмная тема: `border/divider` в переменных = `bg/card` = #17251F, линий на карточках не видно. В коде — #1E2B25, как на панелях чата (1:626, 1:770); в списке чатов (1:332) линия #17251F. Подтвердить один цвет. Ручка листа этим цветом почти не видна (1,1–1,2 : 1).
- Иконка вкладки «Группы»: в кадрах арка не из Phosphor, а у выбранной вкладки — круг. Нужна иконка в двух начертаниях; в коде временно `house-line`.
- Имя группы или человека 28 pt bold и мелкая тень нужны как стили Figma (`Title/Screen`, `Shadow/Small`).
