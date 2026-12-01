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
