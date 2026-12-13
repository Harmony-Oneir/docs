# Аутентификация пользователей (`useriam`)
`useriam` — процесс, в котором работают службы аутентификации пользователей:
| SA | Служба | Обязанности |
|---:|---|---|
| 901 | UserIdm | Управляет учётными данными пользователя: добавляет, изменяет или удаляет PIN; сообщает, какие способы входа настроены |
| 921 | UserAuth | Проверяет пользователя по PIN, а при наличии оборудования — по лицу или отпечатку, и передаёт результат системе |
| 931 | CoAuth | Координирует работу UserAuth и UserIdm с конкретными исполнителями способов входа |
| 941 | PinAuth | Выполняет вход по PIN-коду |

SceneBoard обращается к этим службам при старте экрана блокировки, чтобы узнать, задан ли у пользователя пароль. Если служб нет или они не отвечают, экран блокировки не может решить, что пароля нет, и вместо разблокировки ждёт ввода пароля.

Процесс запускает init при загрузке по конфигу из `useriam_init_group` (`sa_main` с профилем `/system/profile/useriam.json`). Все четыре SA описаны в одном профиле, потому что живут в одном процессе. Используются профили из `sa_profile/default/`: в варианте `dynamic_load` PinAuth выносится в отдельный процесс `pinauth`. 

Службы работают через драйверы `HDI` (`drivers/peripheral/user_auth`, `drivers/peripheral/pin_auth`). Без драйверов процесс может запуститься, но не сможет ответить на запросы о способах входа.

Для сборки `useriam` используйте команду `./make.sh useriam` в контейнере.


# Драйверы HDI
Учётные данные (есть ли PIN и какой) хранят не сами службы, а драйверы HDI `user_auth` и `pin_auth` (`drivers/peripheral/user_auth`, `drivers/peripheral/pin_auth`). Без драйверов процесс `useriam` запускается и регистрирует службы, но на любой запрос о способах входа отвечает ошибкой. В логе это выглядит так:
```
E C02401/USER_AUTH_SA: [GetCredentialInfo] bad hdi
E C02401/USER_AUTH_SA: [ConvertGetCredentialResult] GetCredentialInfo fail, resultCode: 1006
E A01b06/KG: ScreenLock-AccountsModel: getAuthInfo failed
```

Драйверы работают в хост-процессах HDF. Для каждого драйвера в конфигурации HDF продукта (`oneir/hdf_config/uhdf/device_info.hcs`) описан отдельный хост:
| Хост | Пользователь | Драйвер | Служба HDI |
|---|---|---|---|
| `pin_auth_host` | `pin_auth_host (1113)` | `libpin_auth_driver.z.so` | `pin_auth_interface_service` |
| `user_auth_host` | `user_auth_host (1112)` | `libuser_auth_driver.z.so` | `user_auth_interface_service` |

Из `device_info.hcs` при сборке генерируются `hdf_default.hcb` (по нему `hdf_devmgr` решает, какие драйверы загрузить в какой хост) и `hdf_devhost.cfg` (по нему init запускает процессы хостов). Пользователи `pin_auth_host` и `user_auth_host` уже есть в системных `passwd/group`.

Драйверы собираются целями `//drivers/peripheral/user_auth:user_auth_entry` и `//drivers/peripheral/pin_auth:pin_auth_entry`, они входят в группу `useriam`. После изменения `device_info.hcs` нужно пересобрать `//oneir/hdf_config/uhdf:hdf_config`.
