Перед началом работы с `multimodalinput` примените патчи из [oneir_patches](https://github.com/Harmony-Oneir/oneir_patches/tree/main/foundation_multimodalinput_input)


`multimodalinput` (MMI, часть `input` подсистемы `multimodalinput`) — служба ввода OpenHarmony. Она:
* читает устройства ввода ядра (`/dev/input/event*`) через `libinput` / `libevdev` / `mtdev` и `hotplug` через `libudev`;
* нормализует события: клавиатура, мышь и тачпад (ускорение указателя, жесты), касания, джойстик;
* раздаёт события окнам: по раскладке окон от оконного менеджера выбирает окно-получатель и отправляет событие клиенту `libmmi-client` в процессе приложения;
* рисует курсор мыши (через `render_service`) и след касаний;
* обрабатывает системные клавиши и сочетания (`system_keys`, `system_hotkeys`, `ability_launch_config` — запуск приложений по клавишам);
* принимает инъекцию событий (`uinput` для тестов, `uinput_inject` для виртуальных устройств).

Без MMI приложения и `sceneboard` не получают ни клавиатуру, ни мышь.

### Из чего состоит

| Компонент | Путь в образе | Роль |
|---|---|---|
| `libmmi-server.z.so` | `/system/lib64` | Сама служба (SA 3101), загружается через `sa_main` |
| `libmmi-server-common.z.so` | `/system/lib64` | Общая часть сервера |
| `libmmi_mouse_event_normalizer`, `libmmi_touch_gesture_manager`, `libmmi_touch_drawing_handler`, `libmmi_joystick_event_normalization` | `/system/lib64` | Модули по фичам: `input_feature_mouse`, `_touch_gesture`, `_touch_drawing`, `_joystick` |
| `libcursor_drawing_adapter.z.so` | `/system/lib64` | Отрисовка курсора |
| `libmmi_property_name_mapper`, `libmmi_rust`, `libmmi_rust_key_config` | `/system/lib64` | Вспомогательные библиотеки |
| `libmmi-screen_capture.z.so` | `/system/lib64/platformsdk` | Снимок экрана по жесту |
| `librender_service_proxy.z.so` | `/system/lib64` | Связь с RS для курсора |
| `libinput-third-mmi`, `libevdev`, `libmtdev-third-mmi` | `/system/lib64` | Разбор данных от устройств ядра |
| `libinput_proxy_1.0.z.so` | `/system/lib64` | Прокси HDI input; не путать с `libinput` |
| `libmmi-client.z.so`, `libmmi-util.z.so` | `/system/lib64/platformsdk` | Клиентские библиотеки в процессах приложений; уже были в образе |
| `libohinput.so` | `/system/lib64/ndk` | NDK API; уже был в образе |
| `uinput_inject` | `/system/bin` | Служба `mmi_uinput_service` для виртуальных устройств через `/dev/uinput` |
| `uinput` | `/system/bin` | Утилита инъекции событий (`uinput -K ...`, `-M ...`) |
| `multimodalinput.cfg` | `/system/etc/init` | Конфигурация init |
| `mmi_uinput.rc` | `/system/etc/init` | RC-файл службы |
| `multimodalinput.json` (`sa_profile/profiles/3101.json`) | `/system/profile` | Профиль SA для `sa_main` |
| `*.json`, `mouse_icons.dat`, `joystick_layouts.dat` | `/system/etc/multimodalinput` | Конфиги клавиш и ускорения, иконки курсора, раскладки джойстика |
| `mmi_device_config.ini` | `/system/etc` | Конфигурация устройств |
| `multimodalinput.para.dac` | `/system/etc/param` | Права на параметры |


# Сборка
Для сборки `multimodalinput` используйте команду `./make.sh multimodalinput` в контейнере. Init при старте читает `/system/etc/init/*.cfg`, в том числе `multimodalinput.cfg`. Службы там объявлены с `"start-mode": "condition"`, то есть сами не стартуют.

`multimodalinput` = `/system/bin/sa_main /system/profile/multimodalinput.json`. `sa_main` по профилю загружает `libmmi-server.z.so`, служба регистрирует SA `3101` в samgr.



# Ядро: тачпад
```
CONFIG_MFD_INTEL_LPSS_PCI=y
CONFIG_I2C_DESIGNWARE_CORE=y
CONFIG_I2C_DESIGNWARE_PLATFORM=y
CONFIG_GPIOLIB=y
CONFIG_PINCTRL=y
CONFIG_PINCTRL_SUNRISEPOINT=y
CONFIG_I2C_HID_ACPI=y
CONFIG_HID_GENERIC=y
CONFIG_HID_MULTITOUCH=y
```

- Без `GPIOLIB` Kconfig молча выкидывает `PINCTRL_SUNRISEPOINT`, а без pinctrl не работает прерывание тачпада.
- Строку без префикса `CONFIG_` Kconfig игнорирует.
- Проверять результат по `out/kernel/OBJ/linux-6.6/.config`, а не по defconfig.

Ядро создаёт два устройства, `ELAN0630:00 04F3:3072 Mouse` и `... Touchpad`, и MMI берёт оба.

# Проверка на стенде

```bash
H "pidof multimodalinput uinput_inject"                   # оба процесса запущены
H "hidumper -s 3101 -a '-l'"                              # список устройств: клавиатура, Mouse, Touchpad
H "hidumper -s 3101 -a '-w'"                              # окна от sceneboard
H "hidumper -s 3101 -a '-e'"                              # последние события (key / pointer)
H "hidumper -s 3101 -a '-c'"                              # курсор: hasDisplay, hasPointerDevice, размер картинки
H "hidumper -s 10 -a 'RSTree'" | grep -i pointer          # узел курсора в дереве RS
```
