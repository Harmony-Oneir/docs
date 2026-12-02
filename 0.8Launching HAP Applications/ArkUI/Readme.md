ArkUI — это фреймворк интерфейса, большой нативный движок на C++ (libace_compatible и компоненты). Он делает основную работу:
* разбирает декларативное описание интерфейса из кода ArkTS (`Column`, `Text`, `Button`, `@State`);
* строит дерево компонентов, считает разметку и размеры;
* управляет состоянием и перерисовкой, анимациями и жестами;
* отдаёт результат на отрисовку в RS (через узлы RS, как делает `rs_probe`).

ArkUI использует NAPI двумя способами:
1. **Сам предоставляет NAPI-модули**: `napi_group` из нашей группы, то есть `@ohos.router`, `@ohos.curves`, `@ohos.animator`, `@ohos.promptAction`, `@ohos.measure`, `@ohos.font`, `@ohos.mediaquery` и `@ohos.arkui.*`. Это императивные API вокруг интерфейса: переходы между страницами, диалоги, анимации, измерение текста.
2. **Декларативные компоненты подключены к ArkTS иначе**: не через отдельные модули `@ohos.*`, а через мост фронтенда (`frameworks/bridge/declarative_frontend`), встроенный прямо в `libace_compatible`. Когда код SceneBoard пишет `Column() { Text("...") }`, это вызовы этого моста, а не NAPI-модуля.

# Сборка
Для сборки используйте команду `./make.sh ace_engine` в контейнере. 

> В журнале сборки могут присутствовать ошибки от ESLint. Пример ошибки: `203:1   error  Expected indentation of 2 spaces but found 4    indent`
> Откуда они в сборке: на шаге `third_party/jsframework:gen_snapshot` сборочный скрипт копирует исходники старого JS-фреймворка (jsframework, движок для приложений на  JS, модель FA) в `out/`, прогоняет на них ESLint и тесты, а потом собирает снапшот. Код в jsframework написан с отступом 4 пробела, а конфиг ESLint ждёт 2. Отсюда  сотни «ошибок» на каждую строку.
> **На сборку они не влияют**

Перед сборкой примените следующие патчи:
* [0001-js_accessibility_manager-build-without-web.patch](https://github.com/Harmony-Oneir/oneir_patches/tree/main/arkui_ace_engine)
* [0002-ace_translate_manager-build-without-web.patch](https://github.com/Harmony-Oneir/oneir_patches/blob/main/arkui_ace_engine/0002-ace_translate_manager-build-without-web.patch)


ArkUI на устройстве не запускается как отдельная служба. Это библиотека, которая загружается внутрь процесса каждого приложения с интерфейсом и работает там. Единственная служба ArkUI — это `ui_service`. Она нужна для межпроцессных вещей вроде системных диалогов, к основной работе отношения не имеет.


Путь от запуска приложения до кадра на экране:
1. **Прогретый процесс**. appspawn при старте загружает модуль ace (`libappspawn_ace`). Он заранее подтягивает в память ARK-рантайм, appkit и загрузчик ArkUI (`libace_forward_compatibility`, `libace_uicontent`). Это видно в maps у `appspawn`.
2. **Процесс приложения**. AMS → AppMgr → appspawn делает fork, и в потомке запускается главный поток приложения (`MainThread` из `appkit`). Он загружает `.abc` из HAP и создаёт `UIAbility`.
3. **Окно**. У UIAbility вызывается `onWindowStageCreate(windowStage)`. В режиме `SceneBoard` для этого `SceneSessionManager` в процессе `SceneBoard` заранее создаёт сессию окна, а у окна появляется своя поверхность в RS (`RSSurfaceNode`).
4. Загрузка страницы. Код приложения вызывает `windowStage.loadContent('pages/Index')`. Здесь и стартует ArkUI:
  - окно создаёт `UIContent` через `libace_uicontent`;
  - загрузчик (`libace_forward_compatibility`) выбирает реализацию и загружает `libace_compatible.z.so` через `dlopen`. Поэтому сборочная проверка зависимостей её и не видела;
  - создаются контейнер (`AceContainer`), конвейер кадров (`PipelineContext`) и декларативный фронтенд с движком ARK.
5. **Построение интерфейса**. ARK исполняет ArkTS-код страницы. Вызовы `Column`, `Text`, `Button` через мост фронтенда создают дерево компонентов (`FrameNode`). Модули компонентов (`libarkui_button.z.so` и т.д.) подгружаются по мере необходимости.
6. **Кадр**. На каждый сигнал `vsync` конвейер:
- обрабатывает изменения состояния (`@State` и т.п.);
- считает разметку (размеры и положения);
- превращает компоненты в узлы RS (`RSCanvasNode` и др.) со списками команд рисования и отправляет транзакцию в RS по binder.
7. **Отрисовка**. RS добавляет эти узлы под поверхность окна приложения, а поверхность окна SceneBoard включает в своё дерево сцены. Затем RS рисует всё через GPU и отдаёт кадр в composer, а тот выводит на экран.

Таким образом ArkUI нельзя «запустить и проверить» отдельно от приложения. Чтобы увидеть его работу, нужны процесс приложения и окно, то есть в нашем режиме сначала SceneBoard. Сам `SceneBoard` тоже приложение на ArkUI и стартует по этой же цепочке;

Так же необходимо собрать `stub.an` с помощью цели `./make.sh ark_stub`. 

# stub.an — машинный код интерпретатора ARK

`stub.an` — файл с заранее сгенерированным машинным кодом, без которого ARK-рантайм
(`libark_jsruntime.so`) не может исполнить ни одного ArkTS/JS-кода. Слово *stub* в ARK означает
не «заглушку», а небольшие функции на машинном коде, которые генерируются при сборке под конкретную
архитектуру. Расширение `.an` (ARK native) ARK использует для всех файлов с машинным кодом, в том числе
для AOT-кода приложений.

## Что внутри

- **обработчики байткодов asm-интерпретатора**: на каждую инструкцию байткода `.abc` свой фрагмент
  машинного кода. Asm-интерпретатор быстрее интерпретатора на C++;
- **точки входа и переходы**: вход из C++ в интерпретатор (`AsmInterpreterEntry`), вызовы и возвраты
  функций, переходы между интерпретатором, AOT-кодом и рантаймом;
- **быстрые пути** обращения к свойствам объектов, арифметики и части встроенных функций.

При старте ARK загружает `stub.an` и заполняет таблицу точек входа (`thread->GetRTInterface(...)`).
Дальше любой вызов ArkTS-функции из C++ идёт через эту таблицу. Проще говоря `stub.an` определяет как каждая из инструкций в `.abc`  выполняется на этом процессоре.

* **`.abc`** — это сама программа: последовательность инструкций байткода ARK («загрузить свойство», «сложить», «вызвать функцию», «перейти, если…»). Какие инструкции и в каком порядке, решает компилятор ArkTS при сборке приложения. Файл одинаковый для любой архитектуры.
* **`stub.an`** — это реализация этих инструкций в машинном коде x86_64 (или arm64). Для каждой инструкции байткода в нём есть свой обработчик: прочитать операнды, сделать операцию, перейти к следующей инструкции. Плюс общие вещи: вход в интерпретатор из C++, вызовы и возвраты, быстрые пути для объектов и встроенных функций.

## Как собирается

Генерирует его компилятор `ark_stub_compiler` (на LLVM), запускаемый **на хосте** во время сборки:

- `arkcompiler/ets_runtime/ecmascript/compiler/BUILD.gn`, действие `gen_stub_file`:
  `ark_stub_compiler --stub-file=.../stub.an ...` под целевую архитектуру;
- результат: `out/oneir/gen/arkcompiler/ets_runtime/stub.an`;
- цель `//arkcompiler/ets_runtime/ecmascript/compiler:stub.an` (`ohos_prebuilt_shared_library`) ставит
  его в `system/lib64/${arkcompiler_relative_lib_path}/stub.an` (точный путь — в `stub.an_module_info.json`).

Путь, по которому его ищет ARK, задаётся при сборке `libark_jsruntime` макросом `STUB_AN_FILE`
(`arkcompiler/ets_runtime/BUILD.gn`) из тех же переменных, поэтому установка по `module_info`
кладёт файл ровно туда, где его ждут.

## Файл или встроенный блок

В коде ARK два способа загрузки (`ecmascript/compiler/aot_file/stub_file_info.cpp`):

- **на устройстве OpenHarmony** (`PANDA_TARGET_OHOS`): `MmapLoad()` отображает внешний файл
  `STUB_AN_FILE`. Если файла нет, пишет `File not exist` или
  `Can not load stub file ... please execute ark_stub_compiler with options --stub-file` и продолжает работу
  с пустой таблицей;
- **вне OpenHarmony** (хостовые инструменты, превьюер): `Load()` берёт блок, встроенный в библиотеку
  (`_binary_stub_an_start` / `_binary_stub_an_length`).

Для нас важен только первый вариант: в `libark_jsruntime.so` для устройства встроенного блока нет,
нужен отдельный файл.

## Что происходит без него

Проверка зависимостей образа (`NEEDED`) его не видит: это файл данных, а не библиотека. ARK стартует,
но при первом же исполнении байткода берёт из пустой таблицы точку входа `AsmInterpreterEntry` и вызывает
адрес 0.



# Проверка ArkUI

1. `appspawn` жив и не перезапускается

```bash
H "pidof appspawn"
H "begetctl dump_service appspawn | head -30"
H "dmesg | grep -E 'APPSPAWN|appspawn' | tail -10"
```
Норма:
* pid стабилен между вызовами;
* в dmesg регулярно идут `appspawn_kickdog` ... App kick, значит watchdog жив;
* нет строк с signal или exit.

2. Библиотеки ArkUI и Ark-рантайма в адресном пространстве

```bash
cat /proc/\$(pidof appspawn)/maps | grep -oE '/system/lib64/[^ ]*(libace_compatible|libark_jsruntime|stub\.an)[^ ]*' | sort -u
```

Норма:
```bash
/system/lib64/platformsdk/libace_compatible.z.so
/system/lib64/platformsdk/libark_jsruntime.so
```

Если какой-то из этих двух библиотек нет, preload ArkUI не прошёл. Смотрите hilog из шага 3.
Полный список того, что подгружено:
```bash
cat /proc/\$(pidof appspawn)/maps | awk '{print \$6}' | grep -E '\.so|\.abc|\.an' | sort -u
```

3. Preload в hilog

```bash
hilog -x | grep -E 'C03f00|AppSpawn' | grep -v HDC_LOG | tail -50
```

Строки `C03f00/ArkCompiler: remove js pandafile by vm destruct, file: libarkui.components.*` сразу после старта appspawn нормальны: так штатно завершается preload-VM. Это не падение. Отличить одно от другого можно по шагу 1: pid тот же, kick идёт.


Если все перечисленные пункты соответствуют норме, можно собрать тесты командой `./make.sh ace_engine_tests` в контейнере. В системе тесты должны быть размещены по пути `system/bin/tests/ace/util_test` и `system/bin/tests/ace/geometry_test`.
