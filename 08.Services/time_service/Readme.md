# time_service (SA 3702): служба времени

За что отвечает:
* **Системное время**: установка и чтение `wall-clock`, монотонного времени и времени с загрузки.
* **Часовой пояс**: хранит его в параметре `persist.time.timezone` и проверяет имя зоны по `tzdata`.
* **Системные таймеры (`systemTimer`)**: будильники и отложенные задачи для приложений и служб, включая таймеры, которые будят устройство из сна (`*_ALARM` часы ядра).
* **Синхронизация времени по сети** (NTP) при включённом автовремени (сверить: условия запуска).
* **Оповещение системы** об изменениях через common events.

## Интерфейсы
| Слой | Где | Что |
|---|---|---|
| ArkTS / JS | `@ohos.systemDateTime`, `@ohos.systemTimer` (`framework/js/napi`, `framework/js/taihe`) | API приложений |
| Cangjie | `framework/cj` | То же для CJ |
| C API | `interfaces/kits/c` (`time_service.c`) | NDK: чтение часового пояса и т. п. |
| Native inner API | `interfaces/inner_api` → `libtime_client` | `TimeServiceClient` для системных служб |
| Служба | `services` → `libtime_system_ability` | SA 3702, процесс `time_service` |

## Что принимает и что возвращает (основное)

| Вызов | Принимает | Возвращает | Права |
|---|---|---|---|
| `setTime` | Время в мс с начала эпохи | Код ошибки | `ohos.permission.SET_TIME` (системные приложения) |
| `getCurrentTime` / `getRealTime` / `getUptime` | Признак: мс или нс | Время | — |
| `setTimezone` | Имя зоны IANA, например `Asia/Shanghai` | Код ошибки; при неизвестной зоне — отказ | `ohos.permission.SET_TIME_ZONE` |
| `getTimezone` | — | Имя зоны из `persist.time.timezone` | — |
| `createTimer` | Тип (`realtime` / `idle` / `wakeup` / `exact`), повтор, интервал, callback или `WantAgent` | ID таймера | — |
| `startTimer` / `stopTimer` / `destroyTimer` | ID, время срабатывания | Успех или ошибка | — |

Часть функций (`getTimezone`, `getCurrentTime`) клиенты выполняют сами, без IPC: читают параметр и `clock_gettime`.


## С чем работает

- **Ядро**
  - `clock_settime` / `settimeofday` — установка времени.
  - `timerfd` на `CLOCK_REALTIME_ALARM` / `CLOCK_BOOTTIME_ALARM` — будящие таймеры.
  - RTC (`/dev/rtc0`) — сверить.

- **Параметры**
  - `persist.time.timezone` — часовой пояс; значение по умолчанию `Asia/Shanghai` задано в `services/etc/time.para`.
  - Права на параметры задаются в `time.para.dac`.

- **Данные часовых поясов**
  - `tzdata` на устройстве — требуется для проверки и применения часового пояса.

- **Другие службы**
  - `common_event_service` — рассылка событий `COMMON_EVENT_TIME_CHANGED`, `COMMON_EVENT_TIMEZONE_CHANGED`, `COMMON_EVENT_TIME_TICK`.
  - `relational_store` — хранение таймеров между перезагрузками; сверить.
  - `ability_runtime` — `WantAgent` у таймеров.
  - `netmanager` — сеть для NTP.
  - `power_manager` — сон и пробуждение; сверить.

- **Запуск**
  - `init` запускает службу по конфигурации `services/etc/init/timeservice.cfg`.
  - Профиль SA: `services/profile/3702.json`.
 
# Сборка

Для сборки используйте команду `./make.sh time_service` в контейнере. 

Проверка после загрузки:
```bash
param get persist.time.timezone; pidof time_service; hidumper -ls | grep 3702; date
hidumper -s 3702 -a -time
```
