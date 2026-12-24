# Загрузка репозиториев OpenHarmony

Следующая команда инициирует загрузку исходного кода OpenHarmony 7.0:

```
repo init -u https://github.com/openharmony/manifest.git -b OpenHarmony-7.0-Release                                     
repo sync -c --no-clone-bundle -j$(nproc)
```

Исходный код всесит около 100GB. Однако стоит учитывать, что вовремя разработки потребуется дозагрузка тяжелых компонентов и инструментов сборки. Кроме этого, в процессе сборки образуются временные файлы, которые занимают много места. 
Рекомендация: заранее подготовить 500GB свободного места.

# Загрузка репозиториев Oneir

Проект Oneir содержит ряд исправлений необходимых для компиляции OpenHarmony. Кроме этого в проекте используются реализации драйверов, скриптов сборки и программы необходимые для тестирования отдельных компонентов системы. Перед началом сборки загрузите следующие репозитория в папку с исходным кодом OpenHarmony:

```
# Основные скрипты сборки
git clone https://github.com/Harmony-Oneir/oneir.git /mnt/ohos/OpenHarmony7/oneir
# Список исправлений
git clone https://github.com/Harmony-Oneir/oneir_patches.git /mnt/ohos/OpenHarmony7/oneir_patches
# Код програм для тестирования отдельных компонентов
git clone https://github.com/Harmony-Oneir/tests.git /mnt/ohos/OpenHarmony7/tests
# display_composer
git clone https://github.com/Harmony-Oneir/display_composer.git /mnt/ohos/OpenHarmony7/oneir/display_composer
# display_buffer
git clone https://github.com/Harmony-Oneir/display_buffer.git /mnt/ohos/OpenHarmony7/oneir/display_buffer
# hdf_config
git clone https://github.com/Harmony-Oneir/hdf_config.git /mnt/ohos/OpenHarmony7/oneir/hdf_config

```

Файл [описания продукта](https://github.com/Harmony-Oneir/productdefine/blob/main/common/products/oneir.json) положите в папку `productdefine/common/products/`.
Файл по пути `build/subsystem_config.json` заменить на [subsystem_config.json](https://github.com/Harmony-Oneir/productdefine/blob/main/build/subsystem_config.json).

Содержимое папки [rootfs/vendor/etc](https://github.com/Harmony-Oneir/productdefine/tree/main/rootfs/vendor/etc) положите в папку `oneir`.


# Докачиваем тяжелые исходники
```
cd /mnt/ohos/OpenHarmony7/foundation/arkui/ace_engine
git lfs install
git lfs pull --include="frameworks/bridge/arkts_frontend/arkui_idlize/*.tgz"

# Шрифты 

cd /mnt/ohos/OpenHarmony7/base/global/system_resources
git lfs install --local
git lfs pull
ls -l fonts/HarmonyOS_Sans_SC.ttf fonts/HMOSColorEmojiCompat.ttf

```


### is_emulator

В `build/config/BUILDCONFIG.gn` любая сборка для `target_os == "ohos"` и `target_cpu == "x86_64"`
считается сборкой для эмулятора: `is_emulator = true` устанавливается после `declare_args()`, поэтому
аргументом сборки его не отменить. Признак меняет поведение многих компонентов, в том числе `hdc`
(макрос `HDC_EMULATOR`: при незаданном `persist.hdc.mode` демон работает в режиме моста, а USB и TCP
выключаются), `access_token` (`X86_EMULATOR_MODE`) и `selinux_adapter` (`EMULATOR_MODE`). Для `hdcd`
это обходится параметром `persist.hdc.mode=tcp` в `oneir.para`. Для `oneir`, работающего на реальном
железе, правильнее `is_emulator = false`; это потребует изменения `BUILDCONFIG.gn` и проверки
влияния признака на каждый компонент.
