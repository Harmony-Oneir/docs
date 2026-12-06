# ETS-runtime и предзагрузка appspawn
В OpenHarmony 7.0 `appspawn` по умолчанию предзагружает ETS-runtime (статический ArkTS 1.2), а runtime для приложений ArkTS 1.1 достаёт из него. Если ETS-runtime не создаётся, `appspawn` вообще ничего не сохраняет в предзагрузку. Каждое приложение тогда создаёт свой VM без ArkUI, и любой модуль `@native`: (`ohos.curves`, `ohos.router`, `ohos.promptAction` …) не загружается.

## Два рантайма ArkTS

| Параметр | Динамический ArkTS (1.1) | Статический ArkTS (1.2, «ETS») |
|---|---|---|
| Язык | TypeScript-подобный, динамический | Статическая типизация |
| VM | ECMAScript из репозитория `arkcompiler/ets_runtime` (несмотря на название) → `libark_jsruntime.so` | Panda VM из `arkcompiler/runtime_core/static_core` с плагином ETS → `libarkruntime`, `libarktsbase`, `libarktsfile`, `libarktscompiler`… |
| Системные API | NAPI (`/system/lib64/module/**/lib*.z.so`) | ANI (Ark Native Interface); обёртки генерирует Taihe: `*_ani.z.so`, `*_taihe.z.so`, `libani_*` |
| Стандартная библиотека | — | `etsstdlib.abc` и boot-файлы Panda |
| Класс в `ability_runtime` | `JsRuntime` | `ETSRuntime` (внутри есть собственный `JsRuntime` для гибридных приложений) |

## Как appspawn выбирает runtime

`base/startup/appspawn/modules/ace_adapter/ace_adapter.cpp`, `PreloadModule()`:
```cpp
bool preloadEts = GetBoolParameter("persist.appspawn.preloadets", DEFAULT_PRELOAD_ETS_VALUE);         // true
bool unified    = GetBoolParameter("persist.appspawn.hybridspawn.unified", DEFAULT_SPAWN_UNIFIED_VALUE); // true
options.lang = Language::JS;
if ((isHybrid || unified) && preloadEts)
    options.lang = Language::ETS;
auto runtime = Runtime::Create(options);
if (!runtime) { LOGE("LoadExtendLib: Failed to create runtime"); return; }   // ничего не сохраняется
...
Runtime::SavePreloaded(std::move(runtime));
```

`ability_runtime/frameworks/native/runtime/runtime.cpp`:
```cpp
std::unique_ptr<Runtime> Runtime::GetPreloaded(Language key) {
    if (g_preloadedInstance && g_preloadedInstance->GetLanguage() == Language::ETS && key == Language::JS)
        return static_cast<ETSRuntime*>(g_preloadedInstance.get())->MoveJsRuntime();
    return std::move(g_preloadedInstance);
}
```

## boot-файлы

Статическая VM (Panda из `static_core`) похожа на JVM: она исполняет не исходники, а скомпилированные классы в файлах `.abc`. Код приложения ссылается на базовые типы (Object, String, Array, Promise, исключения) и на системные API. Сами эти классы лежат не в HAP приложения, а в системе, в наборе boot-файлов (аналог `rt.jar/bootclasspath` в Java или `boot.art` в Android). `bootpath` — это список таких файлов через `:`, а `/system/framework/bootpath.json` — место, где этот список хранится. `ETSEnvironment` читает его, передаёт VM при создании, и VM заранее загружает эти классы.

Файл собирается при упаковке образа: каждая цель `generate_static_abc` компилирует свои `.ets` в `.abc` компилятором `es2panda` и оставляет фрагмент `*_bootpath.json` со своим путём, а `bootpath_collection.py` склеивает фрагменты. Первые четыре идут в фиксированном порядке, потому что следующие зависят от предыдущих.


| Фрагмент | Что внутри | Аналог в 1.1 |
|---|---|---|
| `ets2abc_etsstdlib_bootabc` | Стандартная библиотека языка (`std.core`: `Object`, `String`, числа, массивы, исключения, `Promise`, коллекции, корутины). Без неё VM не загрузит даже первый класс | Встроено в сам JS-движок |
| `base_sdk` | Базовые утилиты из `ets_utils` (`util`, `buffer`, `process`, контейнеры, `taskpool`/`worker`) в варианте для 1.2 | NAPI-модули из сценария `runtime-napi` |
| `ets2abc_commonsdk_api` / `_arkts` | Общие API SDK на ArkTS 1.2 (`@ohos.*` и `@arkts.*`), реализованные прямо на ArkTS, а не через нативные библиотеки | Часть `.abc` в `/system/etc/abc/` |
| `resource` | Типы ресурсов (`Resource`, `$r(...)`) для `resourceManager`. Их использует ArkUI и почти любое приложение | `resourcemanager` NAPI |
| Остальные (например, `MovingPhotoView`, заголовок окна) | ArkTS-часть отдельных компонентов и API (`.abc` вместе с ANI-библиотеками `*_ani.z.so` / `*_taihe.z.so`) | Соответствующие NAPI-модули |

## Cобрать статический рантайм

Для сборки используйте команду `./make.sh ets_runtime` в контейнере.
| Библиотека | Зачем |
|---|---|
| `libets_environment.z.so` | Окружение ETS; без него `ETSRuntime::Create` не проходит |
| `libets_interop_js_napi.z.so` | Мост между 1.2 и 1.1; через него передаётся вложенный `JsRuntime` |
| `libarkplatform.so` | Платформенный слой (цель в `runtime_core/arkplatform`, а не копия в `static_core/gn/`) |
| `libability_stage_ani.z.so`, `libui_ability_ani.z.so` | ANI-обёртки `AbilityStage` и `UIAbility` для приложений 1.2 |

> **Примечание**: самому SceneBoard (ArkTS 1.1) классы 1.2 не нужны. Но в 7.0 `appspawn` предзагружает ETS-обёртку, и без рабочей статической VM она не создаётся, а вместе с ней не появляется предзагруженный JS-runtime.
