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

## Cобрать статический рантайм

Для сборки используйте команду `./make.sh ets_runtime` в контейнере.
| Библиотека | Зачем |
|---|---|
| `libets_environment.z.so` | Окружение ETS; без него `ETSRuntime::Create` не проходит |
| `libets_interop_js_napi.z.so` | Мост между 1.2 и 1.1; через него передаётся вложенный `JsRuntime` |
| `libarkplatform.so` | Платформенный слой (цель в `runtime_core/arkplatform`, а не копия в `static_core/gn/`) |
| `libability_stage_ani.z.so`, `libui_ability_ani.z.so` | ANI-обёртки `AbilityStage` и `UIAbility` для приложений 1.2 |
