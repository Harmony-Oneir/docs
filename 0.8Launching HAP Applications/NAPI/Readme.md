

NAPI — это механизм вызова нативного кода из ArkTS (аналог Node-API в Node.js). Сам по себе это не функциональность, а «мост»: модуль `@ohos.xxx` — это `.so` в `/system/lib64/module/`, который регистрирует функции, доступные из ArkTS.

# SceneBoard: TODO по NAPI-модулям

## P0 — без этого SceneBoard не стартует

### ArkUI и анимации (часть `ace_engine`, частично `arkui_napi`)
- [x] `arkui.UIContext`, `arkui.StateManagement`, `arkui.node`, `arkui.modifier` — контекст UI, состояние, узлы и модификаторы компонентов *(После сборки ArkUI)*
- [x] `arkui.componentUtils`, `arkui.componentSnapshot`, `arkui.inspector`, `arkui.drawableDescriptor` — размеры компонентов, снимок компонента, инспектор, описание рисуемых ресурсов *(После сборки ArkUI)*
- [x] `arkui.dragController`, `arkui.performanceMonitor`, `arkui.advanced.Dialog` — перетаскивание, мониторинг производительности, готовые диалоги *(После сборки ArkUI)*
- [x] `curves`, `animator`, `matrix4` — кривые анимации, аниматор, матрицы преобразований ([Animations](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/Animations))
- [x] `router`, `prompt`, `promptAction` — переходы между страницами, всплывающие сообщения и диалоги *(После сборки ArkUI)*
- [x] `measure`, `font`, `mediaquery` — измерение текста, регистрация шрифтов, медиазапросы (адаптация к размеру экрана) *(После сборки ArkUI)*
- [x] `@system.app`, `@system.router`, `@system.curves`, `@system.matrix4`, `@ohos.app` — устаревшие псевдонимы тех же модулей *(После сборки ArkUI)*

### Окна, экраны, сессии (часть `window_manager`, частично собрано)
- [x] `sceneSessionManager` — управление сессиями окон (ядро SceneBoard) *(После сборки ArkUI)*
- [x] `screenSessionManager` — сессии экранов на стороне SceneBoard *(После сборки ArkUI)*
- [x] `sessionManagerService` — регистрация SessionManagerService у посредника (SA 4606) *(После сборки ArkUI)*
- [x] `transactionManager` — синхронные транзакции RS для анимаций окон *(После сборки ArkUI)*
- [x] `window`, `display`, `screen` — окна, экраны, режимы *(После сборки ArkUI)*

### Модель приложений (часть `ability_runtime`, частично есть) [ability_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/ability_napi)
- [x] `app.ability.UIAbility`, `app.ability.ServiceExtensionAbility`, `app.ability.AbilityStage` — базовые классы ability, расширения и стадии модуля
- [x] `app.ability.UIExtensionAbility` — UI-расширения (встраиваемые окна других приложений)
- [x] `app.ability.AbilityConstant`, `app.ability.ConfigurationConstant`, `app.ability.contextConstant`, `app.ability.wantConstant` — константы
- [x] `app.ability.abilityManager`, `app.ability.appManager`, `app.ability.missionManager`, `app.ability.application` — управление ability, процессами, задачами (недавние), контекст приложения
- [x] `app.ability.wantAgent` — отложенные действия (кнопки в уведомлениях)

### Пакеты (часть `bundle_framework`) [bundle_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/bundle_napi)
- [x] `bundle.bundleManager`, `bundle.launcherBundleManager` — информация о приложениях, список для рабочего стола
- [x] `bundle.bundleMonitor` — события установки и удаления приложений
- [x] `bundle.bundleResourceManager` — иконки и подписи приложений
- [x] `bundle` — старый API пакетов

### Ресурсы, язык, конфигурация (global-napi) [resource_management](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/resource_management)
- [x] `resourceManager` — ресурсы HAP: строки, картинки, макеты (часть `resource_management`)
- [x] `i18n`, `intl` — язык, регион, форматы дат и чисел (часть `i18n`; нужны и конфиги `/etc/ohos_locale_config/*.xml`, их отсутствие уже видно в логах)
- [x] `configPolicy` — пути к конфигам продукта (часть `config_policy`)
- [x] `deviceInfo`, `systemparameter`, `systemParameterEnhance` — сведения об устройстве, системные параметры (часть `init`)
- [x] `uiAppearance` — тема (светлая/тёмная), размер шрифта (часть `ui_appearance`)

### Данные и события [data-napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/data-napi)
- [x] `settings` — системные настройки через `settingsdata` (часть `settings_data`; нужен также HAP `com.ohos.settingsdata`)
- [x] `data.preferences`, `data.relationalStore`, `data.storage` — локальное хранение (часть `relational_store` / `preferences`)
- [x] `data.dataShare`, `data.dataSharePredicates` — обмен данными между приложениями (часть `data_share`)
- [x] `commonEvent`, `commonEventManager` — системные события (часть `common_event_service`, служба есть)
- [x] `account.osAccount` — пользователи (часть `os_account`, служба есть)
- [x] `events.emitter` — внутренняя шина событий (часть `eventhandler`)

### Язык и рантайм (часть `ets_utils`, `ets_runtime`, `ipc`) [runtime_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/runtime_napi)
- [x] `util` и `util.ArrayList`/`HashMap`/`HashSet`/`LinkedList`/`List`/`Queue`/`Stack`/`json` — утилиты и контейнеры
- [x] `buffer`, `process`, `taskpool`, `worker`, `arkts.collections`, `convertxml` — буферы, процесс, пул задач, потоки, разделяемые коллекции, разбор XML
- [x] `rpc` — IPC из ArkTS
- [x] `hilog` — логирование

### Графика ArkTS [graphics_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/graphics_napi)
- [x] `graphics.drawing`, `graphics.text` — рисование и текст (часть `graphic_2d`)
- [x] `effectKit` — размытие и цветовые эффекты (часть `graphic_2d`)
- [x] `graphics.displaySync` — синхронизация с частотой кадров (часть `graphic_2d`) (*после сборки ArkUI*)
- [x] `multimedia.image` — изображения: иконки, обои (часть `image_framework`)
- [x] `libhgmnapi.z.so` — управление частотой кадров (HGM) из `graphic_2d`

### Нативный код самого SceneBoard (из его исходников, сейчас только ARM)
- [ ] `libeffectrender.so` под `x86_64`
- [ ] `libmultimodalinput.so` под `x86_64`

## P1 — нужно для работающей оболочки

### Ввод (часть `input`) [input_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/input_napi)
- [x] `multimodalInput.keyEvent`, `keyCode`, `mouseEvent`, `touchEvent`, `gestureEvent`, `pointer` — события клавиатуры, мыши, касаний, жестов, курсор
- [x] `multimodalInput.inputMonitor`, `inputConsumer`, `shortKey` — перехват ввода, горячие клавиши
- [x] `inputMethod` — метод ввода (клавиатура на экране, IME)
- [x] `pasteboard` — буфер обмена

### Питание и экран блокировки [power_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/power_napi)
- [x] `power`, `runningLock`, `brightness` — состояние питания, удержание экрана, яркость (часть `power_manager`, `display_manager`)
- [x] `batteryInfo`, `charger`, `thermal` — батарея, зарядка, температура (части `battery_manager`, `thermal_manager`)
- [x] `screenLock` — экран блокировки (часть `screenlock_mgr`)
- [x] `userIAM.userAuth` — разблокировка PIN/биометрией (часть `user_auth_framework`)

### Оболочка [shell_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/shell_napi)
- [x] `wallpaper` — обои рабочего стола (часть `wallpaper_mgr`)
- [x] `notificationManager`, `notificationSubscribe` — центр уведомлений (часть `distributed_notification_service`)
- [x] `app.form.formHost`, `app.form.formInfo`, `app.form.FormExtensionAbility` — виджеты на рабочем столе (часть `form_fwk`)
- [x] `bundle.shortcutManager`, `bundle.installer` — ярлыки, установка и удаление из оболочки
- [x] `systemDateTime`, `systemTimer` — время в строке состояния, таймеры (часть `time_service`)
- [x] `abilityAccessCtrl` — проверка и запрос прав (часть `access_token`)
- [x] `accessibility`, `accessibility.config` — специальные возможности (часть `accessibility`)
- [x] `application.uriPermissionManager`, `application.DataShareExtensionAbility` — права на URI, провайдер данных

### Файлы и отладка [files_debug_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/files_debug_napi)
- [x] `file.fs`, `file.fileuri`, `fileio`, `zlib` — файлы, URI, архивы (части `file_api`, `app_file_service`)
- [x] `hiSysEvent`, `hiTraceMeter`, `hiTraceChain` — системные события, трассировка, отладка
- [ ]  `hidebug` — нет репозитория hiviewdfx_hidebug, нужно скачать
- [x] `sensor`, `vibrator` — датчики (поворот), вибрация

## P2 — значки и функции, можно отложить

### Сеть и связь (строка состояния, пункт управления) (net_napi)[https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/net_napi]
- [x] `net.connection`, `net.http`, `net.sharing`, `net.statistics` — сеть, HTTP, точка доступа, статистика трафика
- [x] `wifiManager` — Wi‑Fi
- [x] `bluetooth.access`, `bluetooth.connection`, `bluetooth.constant`, `bluetooth.a2dp`, `bluetooth.hfp`, `bluetooth.hid` — Bluetooth
- [x] `telephony.call`, `telephony.data`, `telephony.observer`, `telephony.radio`, `telephony.sim` — сотовая связь (на ноутбуке не нужна)
- [x] `nfc.controller` — NFC
- [x] `geoLocationManager` — геолокация

### Медиа [media_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/media_napi)
- [x] `multimedia.audio`, `multimedia.media`, `multimedia.systemSoundManager` — звук, медиа, системные звуки
- [x] `multimedia.avsession`, `multimedia.avCastPicker`, `multimedia.avCastPickerParam` — управление воспроизведением, вывод на другие устройства
- [x] `multimedia.camera` — камера (переключатели в пункте управления)

### Прочее [misc_napi](https://github.com/Harmony-Oneir/docs/tree/main/0.8Launching%20HAP%20Applications/NAPI/misc_napi)
- [x] `resourceschedule.usageStatistics`, `resourceschedule.workScheduler`, `WorkSchedulerExtensionAbility` — статистика использования, фоновые задачи
- [x] `distributedDeviceManager`, `account.distributedAccount` — распределённые устройства и аккаунт
- [x] `enterprise.adminManager` — корпоративное управление (EDM)
- [x] `security.cryptoFramework` — криптография
- [x] `data.unifiedDataChannel`, `data.uniformTypeDescriptor` — единый канал данных (перетаскивание между приложениями)
- [x] `pluginComponent` — встраиваемые компоненты
- [x] `graphics.uiEffect` — эффекты UI
- [x] `app.ability.InsightIntentExecutor`, `ability.featureAbility` — намерения, старая FA-модель

### Вероятно, нет в открытом OpenHarmony (проверить)
- [ ] `pcService.statusBar` — строка состояния режима ПК
- [ ] `fusionsearchclient` — поиск
- [ ] `displayengine.displayengine_napi` — движок отображения
- [ ] `distributedHardware.mechanicManager`
- [ ] `file.keyManager`
