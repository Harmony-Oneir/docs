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


