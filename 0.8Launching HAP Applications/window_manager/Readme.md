
# Режим SceneBoard

Режим включается аргументом сборки `window_manager_use_sceneboard=true` в компоненте `window_manager`
файла [oneir.json](https://github.com/Harmony-Oneir/productdefine/blob/main/common/products/oneir.json):

```json
{
  "component": "window_manager",
  "features": [ "window_manager_use_sceneboard=true" ]
}
```

Аргумент объявлен в `build/ohos_var.gni` (по умолчанию `false`) и действует глобально: под этим условием
в режим SceneBoard переключаются и `ability_runtime`, `ace_engine` и другие части. Проверить, что он
дошёл до сборки: `--reload` печатает `window_manager_use_sceneboard = true`, а в `out/oneir/args.gn`
есть соответствующая строка.

Схема в этом режиме такая:

* в `foundation` работают две SA:
  * **4606** — `MockSessionManagerService` из `libsms.z.so`. Это не классический `WindowManagerService`,
    а посредник: клиенты (`libwm`, приложения) получают у samgr SA 4606, а через неё — `SceneSessionManager`
    из процесса SceneBoard;
  * **4607** — `ScreenSessionManager` (`libscreen_session_manager.z.so`), управляет экранами: получает их
    от RS, ведёт режимы и питание;
* окнами управляет сам `SceneBoard`: `SceneSessionManager` работает внутри процесса приложения `SceneBoard`.
  Это системный HAP на ArkTS и ArkUI, который запускается при загрузке через `ServiceExtensionAbility`;
* окно любого приложения появляется только после того, как `SceneBoard` поднялся и создал для него сессию.

Поэтому для первого кадра в этом режиме нужны: `window_manager` (режим SceneBoard), ArkUI (`ace_engine`)
и сам HAP SceneBoard, собранный и предустановленный как системное приложение. Плюс всё, что SceneBoard
требует при старте: ресурсы, конфиги экранов, ввод.

## Как запускается оконная подсистема

1. AMS при старте пользователя 100 запускает SceneBoard как домашнее приложение.
2. SceneBoard создаёт в своём процессе `SessionManagerService` и передаёт его посреднику в `foundation`
   (`MockSessionManagerService::SetSessionManagerService`). Пользователь определяется по uid вызывающего.
3. Только после этого посредник вызывает `RegisterMockSessionManagerService()`: регистрирует и публикует
   **SA 4606**, ставит параметр `bootevent.wms.ready = true` и подключается к `SceneSessionManager`.
4. Клиенты получают SA 4606 и через неё создают окна.

Без SceneBoard шаги 1–3 не происходят: SA 4606 нет в samgr, клиенты получают `WMError 1004`
(`WM_ERROR_SAMGR`), `Window::Create` не работает. Сам `OnStart()` посредника ничего не публикует,
поэтому одной загрузки `libsms` в `foundation` недостаточно.

Та же точка держит и аккаунт: пользователь 100 становится `active`, когда AMS запустил его домашнее
приложение, а в этом режиме это и есть SceneBoard.

Проверить, дошла ли подсистема до шага 3:

```sh
param get bootevent.wms.ready      # true — SA 4606 опубликована
dmesg | grep 'SA:4606'             # без SceneBoard только OpenSo, без Publish
```

# Профиль foundation

SA 4606 и 4607 живут в процессе `foundation` и должны быть в общем профиле
`oneir/profile/foundation.json` (вместе с 180, 401, 501, 3299).

**В режиме SceneBoard у SA 4606 должен быть `"libpath": "libsms.z.so"`.** Апстримовый
`sa_profile/4606.json` указывает `libwms.z.so`, но в этом режиме цель `wmserver:libwms` — пустая группа
(только конфиги `wms_etc`), а библиотека с SA 4606 собирается из цели `sms`
(`system/lib64/platformsdk/libsms.z.so`). С `libwms.z.so` в `dmesg` видно только `SA:4606 OpenSo`,
и `libsms` вообще не загружается в `foundation`.

Профиль SA 4607 для этого режима берётся из `sa_profile/scene_board/4607.json`
(`libscreen_session_manager.z.so`).

---


# Сборка

Для сборки используйте команду `./make.sh --reload window_manager` в контейнере. Перед сборкой
примените патч
[0001-pip-abc-relative-source-path.patch](https://github.com/Harmony-Oneir/oneir_patches/blob/main/window_window_manager/0001-pip-abc-relative-source-path.patch).



# Проверка на железе

```sh
hidumper -ls                 # RenderService, DisplayManagerService (4607)
wm_probe display screens rsmatch
```







---

# Ограничение: в QEMU окна не проверить

В QEMU оконную подсистему можно запустить, но довести её до работающего экрана нельзя.
Проверять `window_manager` вместе с отрисовкой нужно на реальном железе с GPU Intel.

## Почему

1. **`window_manager` впервые заставляет RS рисовать экран через GPU.** `ScreenSessionManager`
   (SA 4607, режим SceneBoard) при старте создаёт для физического экрана узел дисплея и включает
   его. После этого `RSUniRenderThread` делает GPU-композицию экрана: берёт буфер поверхности экрана
   (линейный DMA-BUF от `display_buffer`) и импортирует его в Vulkan
   (`MakeFromNativeWindowBuffer` → `vkGetNativeBufferPropertiesOHOS`). Без службы экранов RS этот путь
   не проходит, поэтому до появления `window_manager` в QEMU всё работало.

2. **В образе есть Vulkan-драйвер только для Intel.** Единственный ICD —
   `/vendor/lib64/libvulkan_intel.so` (`anv` из `third_party/mesa3d`). Расширения OpenHarmony
   (`VK_OHOS_native_buffer`, `VK_OHOS_external_memory`) в нём реализованы (`anv_ohos.c`,
   `vk_ohos.c`), но драйвер работает только с реальным GPU Intel. В QEMU у гостя только `virtio-gpu`,
   поэтому физических устройств Vulkan нет, устройство не создаётся, и все функции устройства,
   включая расширения OpenHarmony, остаются `NULL`.

3. **RS в ветке 7.0 этого не проверяет** и вызывает функцию расширения по нулевому указателю.

## Как это выглядит в QEMU

Без патча `0003-vulkan-check-ohos-extension-functions.patch` (`graphic_2d`):

- через ~140 мс после старта SA 4607 `render_service` падает с SIGSEGV в потоке `RSUniRenderThread`
  (`fault address: 0x0`);
- init по правилам RS останавливает `composer_host`, `allocator_host` и `foundation` и откладывает
  их перезапуск на 240 с;
- перезапущенный RS без composer через ~20 с выходит, и из-за `critical` у `render_service`
  стенд перезагружается по кругу (`ExecReboot panic`, логи в `/data/log/bbox/*/last_kmsg`).

С патчем RS не падает, в `hilog` появляется
`vkGetNativeBufferPropertiesOHOS is not available`, но экран через GPU не рисуется.

## Что можно проверить в QEMU

- что службы стартуют: в `hidumper -ls` есть `RenderService`, `DisplayManagerService` (4607),
  а `foundation` и RS работают одновременно;
- что в `foundation` загружены `libwms.z.so` и `libscreen_session_manager.z.so`;
- что `ScreenSessionManager` записал параметры экрана (`param get persist.window.screen.width`).

Отрисовку экрана и окон в QEMU проверить нельзя.
