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
