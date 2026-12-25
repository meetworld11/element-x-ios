# Enhanced Security

Решение 2026-12-24 (находка №74): включена часть, которую даёт компилятор, — `ENABLE_ENHANCED_SECURITY: YES` у приложения и расширений (`Select/project.yml`). Это предупреждения безопасности, защита стандартной библиотеки C++ и типизированный аллокатор.

Не включено:

- **`arm64e`** (`ENABLE_POINTER_AUTHENTICATION: NO`): у большинства бинарных SDK нет такого среза, приложение не соберётся.
- **Права `com.apple.security.hardened-process*`**: защита кучи, состояние dyld только для чтения, ограничения dylib и Mach-сообщений. Их надо включить у App ID на developer.apple.com, это делает владелец аккаунта. Права без записи в профиле ломают подпись.

Чтобы включить права:

1. developer.apple.com → Identifiers → `com.selectmessenger.app` → Enhanced Security.
2. `Select/project.yml`, таргет `ElementX`, `entitlements:REPLACE` → `properties`:
   - `com.apple.security.hardened-process: true`
   - `com.apple.security.hardened-process.enhanced-security-version-string: "2"`
   - `com.apple.security.hardened-process.hardened-heap: true`
   - `com.apple.security.hardened-process.dyld-ro: true`
   - `com.apple.security.hardened-process.platform-restrictions-string: "2"`
3. `Select/Tools/bootstrap.sh generate`, установить сборку на устройство и проверить вход, звонок и карту: в симуляторе эти ограничения не проверить.
