PowerManagerService (PMS) — это системная служба OpenHarmony, которая управляет питанием всего устройства. Она решает, в каком состоянии сейчас система, когда гасить экран, когда уходить в сон и что может этому помешать.

**Исходники**: `base/powermgr/power_manager`, компонент `power_manager` подсистемы `powermgr`.

**SystemAbility ID**: `3301`.

**Процесс**: работает в процессе `powermgr`.

Для сборки используйте команду `./make.sh powermgr` в контейнере. Собирать в паре с `DisplayPowerManagerService`.


## Драйвер питания (HDF, `power_host`)

Без драйвера питания PMS не работает: в профиле SA `3301` указано `"min_hdi_proxy_version": ["libpower_proxy_1.3.z.so"]`. Драйвер работает в отдельном процессе `power_host` и регистрирует службу `power_interface_service`.

### Описание хоста в HCS

В `oneir/hdf_config/uhdf/device_info.hcs` должен быть блок хоста:

```
power :: host {
    hostName = "power_host";
    priority = 50;
    uid = "power_host";
    gid = ["power_host", "system", "log"];
    caps = ["BLOCK_SUSPEND"];
    power_device :: device {
        device0 :: deviceNode {
            policy = 2;
            priority = 100;
            moduleName = "libpower_driver.z.so";
            serviceName = "power_interface_service";
        }
    }
}
```

Блок взят из `vendor/hihope/rk3568/hdf_config/uhdf/device_info.hcs`. Из оригинала оставлен только `power_device`: устройства `battery_device` и `thermal_device` не добавлены, потому что их драйверов в образе нет.

Пользователь и группа `power_host` (`3025`) уже заведены в `passwd` и `group` из `base/startup/init/services/etc`.


# power-shell

`power-shell` — консольный клиент PowerManagerService. Он подключается к SA `3301` по binder и вызывает те же методы, что и системные приложения через `@ohos.power`. С его помощью можно разбудить или усыпить систему, изменить яркость экрана и время до его гашения, переключить режим питания, посмотреть и заморозить блокировки сна (running lock) приложений, а также получить дамп машины состояний. Бинарник собирается целью `//base/powermgr/power_manager/utils/shell:power-shell` и ставится в `/system/bin/power-shell`. Список команд выводит `power-shell help`, справку по команде — `power-shell <команда> -h`.

Чаще всего на стенде нужны `power-shell dump -s` (текущее состояние: AWAKE / INACTIVE / SLEEP, время до гашения экрана, когда экран последний раз включался и гас), `power-shell timeout -o 600000` (чтобы экран не гас через 30 с, пока нет `settingsdata`), `power-shell wakeup` и `power-shell display -s <0–255>`. Все переопределения сбрасываются после перезагрузки. Яркость проходит через DisplayPowerManagerService (SA 3308), RenderService и HDI composer, поэтому физически подсветка меняется, только если VDI реализует `SetDisplayBacklight`. Команды `suspend` и `hibernate` могут увести ядро в сон, после чего пропадут Wi-Fi и hdc.
