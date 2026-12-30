
# Порядок сборки

Собирать в такой последовательности:
1. **`storage_daemon`** — системный демон хранилища OpenHarmony. Он готовит ключи шифрования `el2–el5` и создаёт и монтирует каталоги данных каждого пользователя. Без него storage_manager не может завершить `PrepareStartUser`, и пользователь не получает признак «проверен».
2. **`storage_manager`** — системная служба управления хранилищем (SA 5003): по событиям учётных записей она командует storage_daemon готовить, монтировать и разблокировать каталоги пользователей, а приложениям и другим службам даёт API для томов, дисков и статистики места.
3. `BMS`
4. `accountmgr`
5. **`AbilityManager`** — (AMS) центральный класс управления, через который проходят все операции с ability
6. **`installs`** — (SA 511, процесс installs) — исполнитель BMS с правами root. Он распаковывает HAP, создаёт каталоги приложения в `/data/app/el1…el2/100/...` и выставляет права. Без него BMS не установит ни одного HAP, и appspawn будет нечего запускать.
7. **`первое приложение HAP`** — предустановленные приложения кладутся в `/system/app/...`, и BMS ставит их при первой загрузке (сканирование preinstall).
8. **`appspawn`** — когда AppMgr (501) решает запустить приложение, он просит appspawn создать процесс: fork от заранее прогретого процесса, настройка uid, sandbox и namespace, загрузка рантайма. Без него AMS найдёт лаунчер, но процесс не поднимется.
9. **`resource_management`** — библиотека для чтения ресурсов HAP файлов.
10. **`bm`, `aa`** — консольные утилиты для работы с приложениями.
11. **`ArkUI`** — фреймворк интерфейса.
12. `ETS Runtime` — виртуальная машина Ark, которая исполняет байт-код ArkTS 1.1 и JavaScript (`.abc`)
13. `window_manager` — оконная подсистема OpenHarmony: клиентская библиотека окон для приложений (`libwm`), управление экранами (`DMS`), а в режиме сцен — `SceneSessionManager` внутри `SceneBoard` и служба-посредник `SessionManagerService` в `foundation`
14. `SceneBoard`
15. `NAPI` — TODO
16. **`system_resources`** — системные ресурсы OpenHarmony: пакет `SystemResources.hap` (общие цвета, размеры, строки и иконки `$ohos:*` для всех приложений) и системные шрифты, без которых ArkUI не может отрисовать интерфейс.
17. **`wallpaper`** — служба обоев OpenHarmony: SA `wallpaper_service` с конфигом `init` и профилем, клиентская библиотека, NAPI `@ohos.wallpaper` с модулями расширения и обои по умолчанию для рабочего стола и экрана блокировки, которые `SceneBoard` рисует нижним слоем.
18. **`image_plugins`** — плагины декодирования изображений (`extplugin`, определение формата и SVG) с их `.pluginfo`, без которых `ImageSource` не может открыть JPEG и PNG.
19. **`multimodalinput`** — системная служба OpenHarmony, которая читает устройства ввода ядра (клавиатуру, мышь, тачпад, сенсорный экран) через `libinput`, приводит события к общему виду и по раскладке окон от sceneboard отправляет их нужному приложению, а заодно рисует курсор и обрабатывает системные сочетания клавиш.
20. **`screenlock`** — служба блокировки экрана. Вместе с клиентом и NAPI `@ohos.screenLock`; через неё SceneBoard снимает блокировку и сообщает остальной системе о смене состояния.
21. **`useriam`** — службы аутентификации пользователей (процесс `useriam`: UserIdm `901`, UserAuth `921`, CoAuth `931`, PinAuth `941`), через которые SceneBoard узнаёт, задан ли у пользователя пароль, и без которых не может снять блокировку экрана.
22. UIService ArkUI
23. Input Method Framework
24. HUKS
25. settingsdata
26. Settings
27. certmanager
...

---

# Список известных проблем
`RSConnectToRenderProcessProxy::CreateRenderConnection: hasRemoteObj err`
**Статус**: известная проблема, на работу не влияет.
**Симптом**: после запуска SceneBoard в hilog много раз (порядка 50–60 за запуск) повторяется ошибка:
```
E C01406/RSConnectToRenderProcessProxy: RSConnectToRenderProcessProxy::CreateRenderConnection: hasRemoteObj err. 
```

Отрисовка при этом работает: SceneBoard выводит экран блокировки, его узлы есть в дереве RS (`hidumper -s 10 -a 'RSTree'`).


**Причина** В режиме **UniRender + SceneBoard** каждый клиентский конвейер отрисовки (`RSRenderPipelineClient`, создаваемый для каждого `RSUIContext`) пытается открыть отдельное соединение с процессом рендеринга:

`RSRenderServiceConnectHub::GetRenderProcessTokenMaskId` → `RSIConnectToRenderProcess::CreateRenderConnection`

На стенде `render_service` работает в однопроцессном режиме, поэтому клиент не получает объект соединения (`hasRemoteObj = false`). Неудачный результат не кэшируется, и попытка повторяется для каждого нового контекста. Этим объясняется количество строк в логе.

После отказа `tokenMaskId_` клиента остаётся равным `INVALID_TOKEN_MASK_ID`, поэтому транзакции отправляются через соединение с RS по умолчанию.

## Где смотреть в коде

- **Клиент:**
  - `rosen/modules/render_service_base/src/platform/ohos/rs_render_pipeline_client.cpp` — выбор пути по `GetUniRenderEnabled()` и `IsSceneBoardEnabled()`.
  - `rs_render_service_connect_hub.cpp` — `GetRenderProcessTokenMaskId`.
- **Сервер:**
  - `rosen/modules/render_service/core/transaction/rs_connect_to_render_process.cpp`
  - `rosen/modules/render_service/core/transaction/rs_connect_to_render_process_stub.cpp`

## Предположение — не проверено

Клиенту передаётся ссылка на основной объект `render_service`, а не на стаб процесса рендеринга. Обработчик `CREATE_CONNECTION` есть и в `rs_render_service_stub.cpp`, где запрос обрабатывается с другим форматом ответа.

## Что можно проверить позже

Выяснить, откуда клиент получает `connectToRenderRemote`, и затем:

- передавать правильный объект; или
- кэшировать неудачную попытку, чтобы не повторять её для каждого контекста.

---

# Необязательные сервисы и конфиги ArkUI
Эти сообщения появляются при каждом старте SceneBoard. На отрисовку они не влияют: экран блокировки показывается и с ними.

**AceUIService: fail to connect UIMgrService**

`UIMgrService` — системная служба ArkUI (`ui_service_mgr`, исходники в `foundation/arkui/ace_engine/adapter/ohos/services/uiservice`). Через неё приложения и системные компоненты обмениваются событиями UI: всплывающими диалогами, сообщениями между UI-расширениями и т. п. На текущий момент служба не установлена, поэтому клиент не может подключиться, и функции, которые зависят от неё, не работают. Основная отрисовка от неё не зависит.

Проверка:  `"ls /system/profile/ | grep -i ui_service; ls /system/etc/init/ | grep -i ui_service".`

**ApsMonitorImpl: ApsManager handle loaded failed / GetSdrRatio failed**

`ApsManager` — модуль адаптивного управления производительностью графики (тот же `graphic.apsManager`, что встречался среди проприетарных импортов SceneBoard). ArkUI пытается загрузить его во время работы, чтобы получить коэффициент масштабирования отрисовки (SDR ratio). Если модуля нет, используется значение по умолчанию. В исходниках OpenHarmony реализации, скорее всего, нет: это вендорский компонент.
Проверка: `grep -n -B5 -A5 'handle loaded failed' $(grep -rl 'ApsMonitorImpl' foundation/arkui/ace_engine --include=*.cpp | head -1)` покажет, какую библиотеку пытаются открыть.

**Cannot open config file: /etc/arkui/extra_modules_feature_config.json**
Необязательный конфиг ArkUI, который включает дополнительные модули и функции движка. Если файла нет, ArkUI работает с набором функций по умолчанию. Файл можно положить в образ, если он есть в исходниках.
Проверка: `find foundation/arkui/ace_engine -name 'extra_modules_feature_config*'.`

**container.cpp(350) ERROR EACCES**
Ошибка доступа (EACCES) при создании контейнера ArkUI. Чтобы понять, к чему именно нет доступа (файлу, параметру или сервису), нужно посмотреть строку 350:
`sed -n '335,355p' foundation/arkui/ace_engine/frameworks/core/common/container.cpp`.
Возможная причина — SELinux в режиме permissive: файлы в образе пока без меток (`getfilecon errno:61`). Но это предположение, нужно проверить.

