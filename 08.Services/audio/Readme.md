В OpenHarmony аудио HAL (`drivers_peripheral_audio`) может работать с железом двумя путями. 

**Мобильный путь** (ADM, Audio Driver Model) используется на телефонах и платах разработки (например, RK3568 в общем дереве, `drivers_peripheral_audio_feature_alsa_lib = false`). Звуковой драйвер пишется внутри ядра на фреймворке HDF под конкретный кодек и SoC, а HAL общается с ним через HDF-сервисы. Это даёт полный контроль над маршрутами, включая отдельное PCM-устройство для голосовых вызовов через модем, но требует отдельного драйвера под каждую плату. 

**Десктопный путь** (ALSA) используется в эмуляторе, на ПК (`drivers_peripheral_audio_feature_alsa_lib = true`). Звук обслуживает стандартный драйвер Linux (у ноутбуков — `snd_hda_intel` и драйверы HDA-кодеков), а HAL работает с ним из userspace через `alsa-lib`. Маршруты платы описываются в `alsa_adapter.json/alsa_paths.json` и vendor-адаптере (`vendor_render.c/vendor_capture.c`, функции `*GetSceneDev`). Поэтому любое железо, поддерживаемое Linux, работает без собственных драйверов.

В данном документе описывается путь через ALSA.

Перед сборкой необходимо применить исправления из [drivers_peripheral_audio](https://github.com/Harmony-Oneir/oneir_patches/tree/main/drivers_peripheral_audio), которые актуальны для ветки OpenHarmony-7.0-Release. 

# Конфигурация ядра для аудио (путь ALSA)

Ядро ALSA: основа, без неё не будет `/dev/snd/*`.

| Опция | Зачем |
|---|---|
| `CONFIG_SOUND=y`, `CONFIG_SND=y` | Подсистема звука и ALSA |
| `CONFIG_SND_PCM`, `CONFIG_SND_TIMER`, `CONFIG_SND_HWDEP` | Выбираются автоматически драйверами ниже; создают `pcmC*D*`, `timer` и `hwC*D*` |
| `CONFIG_SND_JACK=y`, `CONFIG_SND_JACK_INPUT_DEV=y` | События подключения наушников и микрофона как input-устройств (`Headphone`, `Mic switch`); их может читать `audio_policy` |
| `CONFIG_SND_HRTIMER=y` | Точный таймер ALSA  |

**Контроллер Intel HDA**: встроенный звук почти всех x86-ноутбуков и ПК, а также AMD (тот же драйвер).

| Опция | Зачем |
|---|---|
| `CONFIG_SND_HDA_INTEL=y` | Драйвер контроллера (`snd_hda_intel`) |
| `CONFIG_SND_HDA_HWDEP=y` | Доступ к кодеку (`hwC0D0`) и диагностика |
| `CONFIG_SND_HDA_I915=y`, `CONFIG_SND_HDA_COMPONENT=y` | Связь с `i915` для HDMI/DP-звука. Выбираются автоматически при `CONFIG_DRM_I915`. Без работающего `i915` (например, при `nomodeset`) контроллер на Skylake и новее не доходит до кодеков |
| `CONFIG_SND_INTEL_DSP_CONFIG=y` | Выбор драйвера: legacy HDA или SOF. Без SOF в ядре остаётся legacy HDA |
| `CONFIG_SND_HDA_POWER_SAVE_DEFAULT=1` | Кодек засыпает после 1 с простоя (сейчас — 0; предлагается 1 для экономии батареи) |
| `# CONFIG_SND_HDA_INPUT_BEEP is not set` | PC-speaker через кодек не нужен |

Кодеки HDA: все встроены (`=y`). Они маленькие и без прошивок. Встроенный контроллер ищет драйвер кодека синхронно; при модуле без modprobe он не успеет загрузиться, и кодек уйдёт в Generic.

| Опция | Где встречается |
|---|---|
| `CONFIG_SND_HDA_GENERIC=y` | Запасной драйвер для любого кодека (обязателен: без него карта не регистрируется — `Cannot probe codecs`) |
| `CONFIG_SND_HDA_CODEC_REALTEK=y` | Большинство ноутбуков и материнских плат |
| `CONFIG_SND_HDA_CODEC_CONEXANT=y` | Lenovo, HP (Conexant/Synaptics; стенд — CX8200 `0x14f1510f`) |
| `CONFIG_SND_HDA_CODEC_CIRRUS=y`, `CONFIG_SND_HDA_CODEC_CS8409=y` | Dell, Apple |
| `CONFIG_SND_HDA_CODEC_SIGMATEL=y` | IDT/Sigmatel: старые HP, Dell |
| `CONFIG_SND_HDA_CODEC_ANALOG=y`, `CONFIG_SND_HDA_CODEC_VIA=y`, `CONFIG_SND_HDA_CODEC_CA0132=y` | Реже: старые ПК, Creative |
| `CONFIG_SND_HDA_CODEC_HDMI=y` | Звук через HDMI/DP (Intel, AMD, NVIDIA) |
| `CONFIG_SND_HDA_INTEL_HDMI_SILENT_STREAM=y` | Уменьшает щелчки и потерю начала звука на HDMI-приёмниках |


---

`oneir/hals/audio/`: конфигурация аудио HAL

Каталог взят из `vendor/ohemu/virt/hals/audio` (продукт QEMU, тоже ALSA) и переделан под ноутбуки. Кода здесь нет, только конфиги, которые читает `drivers_peripheral_audio` (HAL) и `audio_policy`.

| Файл | В образе | Что делает | Отличие от virt |
|---|---|---|---|
| `alsa_adapter.json` | `/vendor/etc/hdfconfig/` | Связывает адаптер HAL `primary` с картой ALSA | `cardId: 0`, `cardName: "PCH"`. Карта ищется по номеру, имя используется только для лога (обязательно, иначе `cardName is null!`). Контролы громкости не заданы, поэтому громкость регулируется программно в `audio_server` |
| `alsa_paths.json` | `/vendor/etc/hdfconfig/` | Задаёт маршруты и mixer-контролы для динамика, наушников и микрофона в каждой сцене | Файл пустой: выбор путей в HAL выключен (`hal_notsupport_pathselect = true`). Имена контролов у кодеков различаются, а переключение динамика и наушников по jack-detect выполняет HDA-драйвер ядра |
| `audio_adapter.json` | `/vendor/etc/hdfconfig/` | Список адаптеров HAL и их портов (`primary`, `usb`, `a2dp` и др.) | Без изменений |
| `audio_paths.json` | `/vendor/etc/hdfconfig/` | Маршруты для ADM-пути | Без изменений; в ALSA-режиме, скорее всего, не используется (проверить по логу) |
| `config/x86_64/audio_policy_config.xml` | `/vendor/etc/audio/` | Описывает устройства и потоки для `audio_policy`: модули, пины, форматы и частоты | Взят как есть; ещё не проверен на соответствие нашим адаптерам |
| `audio_effect.json`, `config/audio_policy_config_new.xml`, `config/{arm,arm64,riscv64}/` | Не ставятся | — | Остались от шаблона; эффекты выключены. Можно удалить |
| `product.gni` | — | Флаги `virt` | Удалён: флаги задаются в `oneir.json` |

Для сборки конфигурации аудио используйте команду `./make.sh audio_hal` в контейнере.

# Сервисы аудио

Над HAL работают два системных сервиса из `foundation/multimedia/audio_framework`. Приложения и `ohos-audioManager` обращаются к ним через binder.

| - | `audio_server` | `audio_policy` |
|---|---|---|
| Роль | Движок звука: принимает потоки от клиентов, микширует и ресемплирует их, регулирует громкость программно и передаёт звук в HAL | «Мозг»: определяет доступные устройства и маршруты потоков (динамик, наушники, HDMI, Bluetooth), управляет громкостью по типам потоков и приоритетами (например, звонок перебивает музыку) |
| SA | `3001` | `3009` |
| Профиль SA | `sa_profile/pulseaudio.json` | `sa_profile/audio_policy.json` |
| Цель сборки | `services/audio_service:audio_service_packages` | `services/audio_policy:audio_policy_packages` |
| init | `services/audio_service/etc/audio_server.cfg` | Процесс и cfg  |
| Конфиги | — | `/vendor/etc/audio/audio_policy_config.xml` ( из `oneir/hals/audio`) и общие конфиги пакета: `audio_interrupt_policy_config`, `audio_strategy_router`, `audio_usage_strategy`, `audio_device_config`, `audio_volume_config`, `audio_policy_global_config`, `audio_converter_config`; параметры — `audio_config.para` |

**Цепочка запуска**:
1. HDF поднимает хост HAL (`audio_host`), который регистрирует HDI-сервис `audio_manager_service`. Хост должен быть описан в HCS продукта (`device_info.hcs`) и в cfg `hdf_devhost`. Без узла audio-хоста HAL физически не запустится, даже если библиотеки лежат в образе.
2. `audio_policy` стартует, читает `audio_policy_config.xml` и через HDI открывает адаптеры HAL (`primary`, `usb`, `a2dp`).
3. `audio_server` загружает модули вывода (sink) и ввода (source) по командам от `audio_policy` и открывает PCM через HAL.

Для сборки `audio_server` и `audio_policy` используйте команду `./make.sh audio` в контейнере.

Init запускает `sa_main /system/profile/audio_server.json`, а `sa_profile` склеивает оба JSON в этот файл. Отдельной службы `audio_policy` нет. Если `audio_policy` не поднимется, упадёт или зависнет весь `audio_server`. Служба `disabled: 1`, её стартует `start audio_server` в конце `post-fs-data` из `/system/etc/init/audio_server.cfg`.
