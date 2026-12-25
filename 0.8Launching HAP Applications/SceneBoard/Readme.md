# SceneBoard

SceneBoard — системный компонент оконной подсистемы OpenHarmony, который координирует отображение экранов, окон и системного интерфейса. Он служит средой для системных компонентов, таких как рабочий стол, обои, экран блокировки и System UI, и управляет расположением окон, их иерархией и взаимодействием с экранами. SceneBoard рассчитан на разные типы устройств, включая телефоны, планшеты и ПК.
SceneBoard является HAP приложением, поэтому для сборки потребуется докер контейнер [HAP assembly](https://github.com/Harmony-Oneir/docs/tree/main/02.Build%20environment/HAP%20assembly). SceneBoard зависит от системных интерфейсов, которые недоступны обычным пользовательским приложениям. Поэтому для его сборки потребуется расширенный набор SDK (см. детали в `HAP assembly`).

# Сборка

Для сборки SceneBoard под Desktop (`2in1`) используйте следующую команду:

```bash
docker run --rm -it \
  -v ohos-sdk:/sdk \
  -v $TREE/foundation/window/window_scene_board:/project \
  -v $PWD/out:/out \
  hap-builder --sdk 7.0-Release --full --module pc_sceneboard \
    --pre 'node hvigor/update-sdk-interface.js $OHOS_SDK_PATH'
```

Результат сборки:

```
Готовые пакеты:
    ./product/pc/build/default/outputs/default/pc_sceneboard-default-signed.hap
    ./product/pc/build/default/outputs/default/pc_sceneboard-default-unsigned.hap
>>> Скопировано в /out

```

Установить SceneBoard в систему может только `BMS` опираясь на список предустановленных приложений (см. детали в [preinstall-config](https://github.com/Harmony-Oneir/productdefine/blob/main/preinstall-config/Readme.md)).

# Цифровая подпись
На устройстве лежит список доверенных корней: `/system/etc/security/trusted_root_ca.json`, в дереве он в `base/security/appverify/.../config/`. При установке BMS проверяет, что цепочка сертификата HAP и профиля (`.p7b`) приводит к одному из этих корней.

Что приложению разрешено, определяет профиль (`.p7b`), а не ключ: `apl` (`normal`, `system_basic` или `system_core`), app-feature: `hos_system_app`, разрешённые ACL и `bundle-name`. Профиль подписывается ключом издателя профилей, поэтому прописать себе `system_core` может только тот, у кого есть этот ключ.

Отпечаток `app_signature` в `install_list_capability.json` дополнительно связывает привилегии предустановки с конкретным сертификатом.

Для генерации ключей используйте следующую команду ([gen-oneir-keys.sh](https://github.com/Harmony-Oneir/oneir/blob/main/gen-oneir-keys.sh)):

```bash
TREE=/mnt/ohos/OpenHarmony7 bash gen-oneir-keys.sh ~/keys/oneir
```

Команда складывает все файлы в `~/keys/oneir/`:
```
~/keys/oneir/
├── oneir.p12                 # хранилище всех пяти закрытых ключей
├── app-release.cer           # цепочка: ключ приложения → CA приложений → корень
├── sceneboard-profile.json   # профиль SceneBoard до подписи
├── sceneboard.p7b            # подписанный профиль
├── sign.conf                 # alias и пароли для hap-builder
└── ca/
    ├── root-ca.cer           # корень oneir
    ├── app-ca.cer            # промежуточный CA приложений
    ├── profile-ca.cer        # промежуточный CA профилей
    └── profile-release.cer   # цепочка: ключ профилей → CA профилей → корень
```


### Профиль `sceneboard.p7b`

Шаблон из `autosign` был адаптирован под конкретные требования `SceneBoard`:

* **Тип профиля:** `release` (список UDID устройств не требуется).
* **Bundle Name:** `com.ohos.sceneboard`.
* **APL:** `system_core`.
* **App Feature:** `hos_system_app`.
* **Сертификация:** `distribution-certificate` содержит сертификат `oneir-app`, поэтому профиль действителен только для HAP, подписанных этим ключом.

#### Распределение файлов и данных

| Ресурс | Куда помещается / Куда идёт | Примечание |
|---|---|---|
| `oneir.p12`, `app-release.cer`, `sceneboard.p7b`, `sign.conf` | В `hap-builder` | Используется ключ `--key oneir` |
| `ca/root-ca.cer` | В `trusted_root_ca.json` в образе | Корневой сертификат доверия |
| `app-release.cer`, `ca/profile-release.cer` | В `trusted_apps_sources.json` | Источники доверенных приложений |
| **Отпечаток SHA-256** (из вывода скрипта) | В `install_list_capability.json` | Для привязки привилегий к приложению |

**Важное примечание:**
Данный профиль создан под один конкретный пакет. Для других системных приложений повторно генерировать ключи не требуется: достаточно создать новый `.p7b` с соответствующим `bundle-name`, используя команду `sign-profile`.

На устройство уходят открытые сертификаты.

**Внутри каждого HAP**. При подписи `hap-builder` встраивает в пакет цепочку `app-release.cer` и профиль `sceneboard.p7b`, внутри которого лежит цепочка `profile-release.cer`. Устройство получает их вместе с приложением, отдельно класть ничего не нужно.

**Доверенные корни в образе**. Чтобы устройство приняло эти цепочки, оно должно доверять корню oneir. Это задают два файла:

```
/system/etc/security/trusted_root_ca.json      # корни, к которым должна сходиться цепочка
/system/etc/security/trusted_apps_sources.json # какие издатели профилей и приложений допустимы
```
Дописать oneir в списко доверенных сертификатов (файл [add-oneir-trust.py](https://github.com/Harmony-Oneir/oneir/blob/main/add-oneir-trust.py)):

```
python3 add-oneir-trust.py /mnt/ohos/OpenHarmony7 ~/keys/oneir
```

В файле [install_list_capability.json](https://github.com/Harmony-Oneir/productdefine/blob/main/preinstall-config/install_list_capability.json) необходимо записать актуальный `app_signature`. Его можно получить командой:

```bash
awk '/BEGIN CERT/{n++} n==1' ~/keys/oneir/app-release.cer \
  | openssl x509 -noout -fingerprint -sha256 | cut -d= -f2 | tr -d ':'
```

# Подписать SceneBoard 

Что бы собрать подписанный SceneBoard запустите команду сборки с переданным путем к ключу:

```bash
TREE=/mnt/ohos/OpenHarmony7/
docker run --rm -it \
  -v ohos-sdk:/sdk \
  -v ~/keys:/keys:ro \
  -v $TREE/foundation/window/window_scene_board:/project \
  -v $PWD/out:/out \
  hap-builder --sdk 7.0-Release --full --key oneir --module pc_sceneboard \
    --pre 'node hvigor/update-sdk-interface.js $OHOS_SDK_PATH'
```

Инструмент для ручной подписи:

```bash
TOOL=$(find /mnt/ohos/OpenHarmont7/developtools/hapsigner -name 'hap-sign-tool*.jar' | head -1)
```

Проверка подписи:

```bash
HAP=out/pc_sceneboard-default-signed.hap
java -jar $TOOL verify-app -inFile $HAP -outCertChain /tmp/sb-chain.cer -outProfile /tmp/sb-profile.p7b
```


# SceneBoard: тип устройства 2in1
При запуске системы `BMS` ищет файлы для установки и сверяет их тип с типом текущей системы. HAP приложение может быть собрано под телефон, планшет, машину. Поскольку наша система является 2в1, SceneBoard должен быть собран под эту систему. В противном случае `BMS` вернет ошибку:

```
HapVerify result 0
CheckInstallCondition: CheckDeviceType failed due to errorCode : 8519725
ProcessBundleInstall: check install condition failed 8522209
```

Проверить тип устройства:
```bash
param get const.product.devicetype       → 2in1
param get const.build.characteristics    → 2in1
```

А модуль pc_sceneboard в исходниках объявлял только default (телефон). BMS не ставит HAP, в deviceTypes которого нет типа текущего устройства. 
Для решения вопроса в исходниках SceneBoard  (`foundation/window/window_scene_board`) необходимо изменить тип устройства. 

1. `product/pc/src/main/module.json5`

```
"deviceTypes": [
  "2in1"
],
```

2. `product/pc/src/main/syscap.json`: **убрать**

`hvigor` требует, чтобы `devices.general` в `syscap.json` совпадал с `deviceTypes`. Но схема `syscap.json` в SDK 7.0 не допускает `2in1`. Поэтому с 2in1 файл использовать нельзя. Он необязательный (нужен только для генерации rpcid.sc), так что его просто удаляем `syscap.json`.




# Способности (abilities)
abilities — это единицы, из которых состоит любое приложение OpenHarmony, в том числе SceneBoard. Каждая способность — отдельная «точка входа», которую система (AMS в foundation) умеет запускать, останавливать и к которой можно подключиться. Список способностей приложение объявляет в module.json5. После установки он попадает в BMS, и по нему AMS решает, что и когда поднимать.

Виды способностей:

* `UIAbility` — способность с окном и интерфейсом, «экран» приложения. У обычного приложения это `EntryAbility`;
* `ExtensionAbility` — фоновые точки входа для конкретных задач, у каждой свой тип: `ServiceExtension` (служба), `FormExtension` (поставщик карточек), `DataShareExtension` (поставщик данных, как у `settingsdata`), `InputMethodExtension` (клавиатура), `WallpaperExtension`, `UIExtension` (кусок интерфейса, встроенный в чужое окно) и т. д.

SceneBoard — это не «одна программа рабочего стола», а набор способностей в одном приложении `com.ohos.sceneboard`:
* **главная UIAbility** — сама системная оболочка. Её AMS запускает при старте пользователя как «интерфейс системы». Она рисует сцены: рабочий стол, док, строку состояния, экран блокировки, а также управляет окнами других приложений через SceneSessionManager;
* **набор ExtensionAbility (ServiceExtension)** — части системного интерфейса, которые другие службы вызывают по необходимости: системные диалоги (Dialog-ServiceExtensionAbility из ваших логов), расширения строки состояния (statusbarextension), экран блокировки, уведомления, громкость, клавиши питания и т. п. Каждую из них AMS подключает отдельно, когда кто-то просит «покажи диалог» или «обнови значок».

## SceneBoard_NotificationManagement

SceneBoard_NotificationManagement является дополнительным модулем (способностью) пакета SceneBoard `com.ohos.sceneboard`. Название модуля — `default_notificationmanagement`, исходный код находится в папке `feature/notification/notificationmanagement`.

У модуля нет собственного окна или значка. Он предоставляет только экраны настроек уведомлений и панели состояния, которые другие приложения встраивают в свои окна в качестве `UIExtensions`. 

**Точка входа 1. NotificationUIExtAbility, раздел уведомлений и строки состояния**

Не экспортируется. Вызывать его могут только системные приложения — на практике это приложение «Настройки».

**Точка входа 2. NotificationManangerUIExtensionAbility, полуэкранная панель для приложения**

Экспортируется, один процесс на вызов. Любое приложение может открыть её, чтобы показать пользователю «настройки уведомлений для этого приложения» в виде полуэкранной панели поверх собственного окна.

Для сборки используйте следующую команду:

```bash
cd /mnt/ohos/OpenHarmony7
sudo docker run --rm -it \
  -v ohos-sdk:/sdk \
  -v ~/keys:/keys:ro \
  -v /mnt/ohos/OpenHarmony7:/mnt/ohos/OpenHarmony7 \
  -v /mnt/ohos/OpenHarmony7/oneir/hap-builder/out:/out \
  -e PROJECT=/mnt/ohos/OpenHarmony7/applications/standard/window_scene_board \
  hap-builder --sdk 7.0-Release --full --key oneir --module default_notificationmanagement \
  --pre 'node hvigor/update-sdk-interface.js $OHOS_SDK_PATH' 
  ```

