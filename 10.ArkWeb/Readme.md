Из чего состоит ArkWeb

```
Приложение (ArkTS)
 ├─ компонент Web { src: … }          ← ArkUI: показывает страницу, ловит касания
 └─ import webview from '@ohos.web.webview'
                                      ← NAPI: WebviewController — loadUrl, runJavaScript,
                                        куки, загрузки, мост JS ↔ ArkTS
          │                       │
          ▼                       ▼
 libace (ArkUI, pattern Web)    libwebview_napi.z.so
          │                       │
          └──────────┬────────────┘
                     ▼
     libarkweb_core_loader.so (ohos_nweb)
     NWebHelper: находит движок, загружает его, отдаёт объекты NWeb
                     │
                     ▼
     glue, половина «webview» (системная)
     переводит C++-интерфейсы в таблицы C-функций
                     │   dlopen("libarkweb_engine.so")
 ════════════════════╪══════════════════════ граница: система ↑ / движок ↓
                     ▼
     glue, половина «webcore» (движковая) — исходники открыты, их просто компилируем
                     │
                     ▼
     реализация NWebEngine, NWeb, NWebPreference, …   ← это пишет поставщик движка
                     │
                     ▼
     сам движок (у Huawei — Chromium в Oneir — WPE WebKit)
```

* NAPI (`@ohos.web.webview`) и компонент Web из ArkUI — два входа для приложения. Компонент отвечает за показ и ввод, NAPI — за управление: загрузить адрес, выполнить JS, работать с куками. Ни тот, ни другой ничего не знают о WPE WebKit.
* Оба обращаются к загрузчику `libarkweb_core_loader.so`. Он через glue загружает `libarkweb_engine.so` и дальше работает с ним через интерфейсы `NWebEngine`, `NWeb` и так далее из `ohos_interface/include/ohos_nweb/`.
* Всё, что выше черты, — системная сторона. Её мы не трогаем, только добавляем в образ.

Задача — реализовать свою `libarkweb_engine.so`.

# Порядок действий 

1. Сборка и проверка [oneir-wpe](https://github.com/Harmony-Oneir/oneir-wpe) под OpenHarmony (TODO)
2. Сборка `arkweb_system`
