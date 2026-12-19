# settingsdata (хранилище системных настроек)

Это системное приложение `com.ohos.settingsdata` (`applications/standard/settingsdata`). Внутри него работает поставщик данных (`DataShareExtensionAbility`), который хранит системные настройки в реляционной базе (RDB) и отдаёт их всем желающим через `DataShare`. Это аналог `Settings.System` / `Settings.Secure` в Android.

Что хранит. Таблицы ключей и значений:

* `SETTINGSDATA` — общие настройки устройства: имя устройства, режим полёта, формат времени и т. п.;
* `USER_SETTINGSDATA_<userId>` — настройки конкретного пользователя: яркость, тема, параметры мыши и клавиатуры, звук и т. п.;
* `USER_SETTINGSDATA_SECURE_<userId>` — защищённые настройки пользователя (запись только для системных служб).

Как к нему обращаются. По адресу вида `datashare:///com.ohos.settingsdata/entry/settingsdata/USER_SETTINGSDATA_100?Proxy=true`. 

Есть два пути:

* **тихий доступ** (`Proxy=true`): запрос обслуживает служба данных `distributeddata` (SA `1301`) прямо из базы поставщика, не запуская само приложение. Для этого у неё в справочнике (meta) должны быть сведения о базе `settingsdata`;
* **обычный доступ**: система поднимает процесс `settingsdata` и отправляет запрос его расширению. Это дольше.


**Как ставится**. Как предустановленное приложение: HAP в `/system/app/...` плюс запись в конфиге предустановки. Процесс поставщика по запросу поднимает AMS через `appspawn`.


# Сборка

Перед сборкой необходимо создать файл `~/keys/oneir/settingsdata-profile.json`:
```
{
  "version-name": "2.0.0",
  "version-code": 2,
  "app-distribution-type": "os_integration",
  "uuid": "5027b99e-5f9e-465d-9508-a9e0134ffe18",
  "validity": {
    "not-before": 1594865258,
    "not-after": 1689473258
  },
  "type": "release",
  "bundle-info": {
    "developer-id": "OpenHarmony",
    "distribution-certificate": "<cert>",
    "bundle-name": "com.ohos.settingsdata",
    "apl": "normal",
    "app-feature": "hos_system_app"
  },
  "acls": {
    "allowed-acls": [
      "ohos.permission.INSTALL_BUNDLE",
      "ohos.permission.MANAGE_SECURE_SETTINGS",
      "ohos.permission.MANAGE_BLUETOOTH"
    ]
  },
  "permissions": {
    "restricted-permissions": []
  },
  "issuer": "pki_internal"
}
```

Ключи для подписи используются такие же как для SceneBoard:

```bash
mkdir -p ~/keys/oneir-settingsdata
cd /home/admin0/keys/oneir-settingsdata
cp ../oneir/oneir.p12 ../oneir/app-release.cer ../oneir/sign.conf .
```
