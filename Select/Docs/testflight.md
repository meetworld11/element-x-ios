# TestFlight

Конфиг сборки — `Select/project.yml`. Release ходит на `selectmessenger.com`, Debug — на стенд `select.test`.

| Что | Значение |
|---|---|
| Команда | `BJRCHMSG9M` |
| Приложение | `com.selectmessenger.app` |
| Расширение уведомлений | `com.selectmessenger.app.nse` |
| Расширение «Поделиться» | `com.selectmessenger.app.shareextension` |
| App Group | `group.com.selectmessenger.app` |
| Pusher в Release | `com.selectmessenger.app.ios.prod` |

Перед каждой новой загрузкой той же версии увеличить `CURRENT_PROJECT_VERSION` и выполнить `Select/Tools/bootstrap.sh generate`. Версия у приложения и расширений общая.

## Без права на фильтрацию уведомлений

Право `com.apple.developer.usernotifications.filtering` выдаёт Apple по заявке. Пока его нет:

- **Звонки.** `CXProvider.reportNewIncomingVoIPPushPayload` [требует это право](https://developer.apple.com/documentation/callkit/cxprovider/reportnewincomingvoippushpayload(_:completion:)). Вызов вернёт ошибку, и `NotificationHandler` покажет звонок обычным уведомлением: телефон не зазвонит, если приложение закрыто.
- **Лишние уведомления.** Расширение отбрасывает пустым содержимым удалённые сообщения, неподдерживаемые события, уведомления отключённого аккаунта и события, которых нет на сервере или которые отфильтровал SDK (`eventNotFound`, `eventFilteredOut`, `eventRedacted`). Первый push после перезагрузки телефона оно заменяет своим «пришли сообщения, пока вы были не в сети». Без права iOS, скорее всего, покажет исходный текст push от сервера. Документация Apple этот случай не описывает, проверить на устройстве.

После одобрения:

1. developer.apple.com → Identifiers → `com.selectmessenger.app.nse`: включить выданное право, если Apple не включила его сама.
2. В `Select/project.yml`, таргет `NSE`, `entitlements` → `properties`: добавить `com.apple.developer.usernotifications.filtering: true`.
3. `Select/Tools/bootstrap.sh generate`, новая сборка, проверить входящий звонок при закрытом приложении.

### Черновик заявки

Форма: <https://developer.apple.com/contact/request/notification-service>. Отправляет владелец аккаунта. Названия полей могут отличаться.

- **App name:** Select
- **App bundle ID:** com.selectmessenger.app
- **Notification Service Extension bundle ID:** com.selectmessenger.app.nse
- **Team ID:** BJRCHMSG9M

> Select is a messaging app with end-to-end encrypted chats and calls, built on the open Matrix protocol. The app is in development and will be distributed through TestFlight first.
>
> **Why the server cannot filter.** In encrypted chats our server only sees that an encrypted event was sent. It cannot tell a text message from an incoming call, a message deletion or another event that has nothing to show. It therefore sends an alert push for the event, and the Notification Service Extension fetches and decrypts it on the device. Only the extension knows whether the user should see a notification.
>
> **What the extension suppresses:**
>
> 1. Incoming calls. The extension checks that the call is recent and still active, passes it to the app with `CXProvider.reportNewIncomingVoIPPushPayload`, and the app reports it to CallKit. The original push has to be suppressed, or the user would see a banner on top of the incoming call screen. This method requires the entitlement.
> 2. Deleted messages. When a message is deleted, the extension removes its delivered notification. The deletion itself must not show a new one, and neither must a message that was deleted before its push arrived.
> 3. Events that should not raise a notification, such as reactions, room state changes, call signalling, device verification and unsupported message types.
> 4. Events the user should not be notified about: the account's notifications are off in the app, or the user's notification rules, evaluated on the device after decryption, filter the event out.
> 5. Events that can no longer be found on the server.
> 6. The first push after the device restarts, when messages may have been missed. The extension replaces it with one local notification that says there are new messages.
>
> Other messages are shown. We do not use the extension to run in the background, to track users or to collect data. If the extension runs out of time, the notification is delivered rather than dropped.
>
> Without the entitlement, incoming encrypted calls do not ring when the app is closed, and users see notifications for deleted messages and technical events.

## Export compliance

`ITSAppUsesNonExemptEncryption` = `NO`, значение upstream; с ним App Store Connect не задаёт вопросов о шифровании. Решение и ответственность — владельца аккаунта Apple, это не юридическое заключение.

- В приложении своё сквозное шифрование: Olm и Megolm из matrix-rust-sdk. Это не только шифрование iOS.
- Они построены на стандартных алгоритмах (Curve25519, AES, HMAC-SHA-256). Для стандартных алгоритмов вне iOS Apple [просит](https://developer.apple.com/help/app-store-connect/reference/export-compliance-documentation-for-encryption) только французскую декларацию, и только при распространении во Франции.
- Поэтому `NO` подходит, если **Франция исключена** в Pricing and Availability. Для Франции нужна декларация, тогда ключ — `YES` и `ITSEncryptionExportComplianceCode`.
- Если App Store Connect всё же спросит: шифрование есть; стандартные алгоритмы вместо шифрования iOS или вместе с ним; Франция — нет.
- Отдельно от Apple правила США могут требовать ежегодный отчёт (self-classification report). Уточнить у юриста до публичного выпуска.

## Аналитика и отчёты об ошибках

Данные не отправляются. `Components/Secrets/Secrets.swift` содержит заглушки `*.localhost`, а не пустые значения, поэтому важны и условия в коде:

- **Sentry** включается только при `analyticsConsentState == .optedIn` (`AppCoordinator.setupSentry`), PostHog — тоже только с согласия (`AnalyticsService`, `NativeCallAnalytics`). `SelectRootFlowHook` ставит `.optedOut` на каждую сессию, до входа значение `.unknown`.
- **Rageshake:** в экранах Select нет кнопки «Сообщить об ошибке»; адрес — `rageshake.localhost`.

Настоящие ключи в `Secrets.swift` не добавлять.
