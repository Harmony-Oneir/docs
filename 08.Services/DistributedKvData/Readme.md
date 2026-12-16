DistributedKvData — это системная служба OpenHarmony для хранения данных. Название историческое: начиналась она как распределённое KV-хранилище с синхронизацией между устройствами. Сейчас это общий «data manager» сразу для нескольких видов данных.

**Исходники**: `foundation/distributeddatamgr/datamgr_service`, клиентская часть в `foundation/distributeddatamgr/kv_store`.
**SA ID**: `1301` .
**Процесс**: distributeddata (`/system/bin/distributeddata`, cfg `distributeddata.cfg`). Данные лежат в `/data/service/el1/public/database/distributeddata/`.

Служба держит одну SA, но внутри у неё набор «feature»-сервисов, которые подгружаются как плагины:

**KvStore**. Single/Device KV-хранилища приложений (`@ohos.data.distributedKVStore`), их хранение и синхронизация между устройствами.
**RDB distributed**. Распределённые таблицы реляционных БД.
**DataShareService**. Серверная часть DataShare для «тихого» доступа к данным: приложения и службы читают чужие данные по URI `datashare:///...`, не поднимая HAP провайдера.
**Object, Cloud**. Распределённые объекты и облачная синхронизация.
**Метаданные**. Ключи шифрования, кто какое хранилище создал, политики.

Для синхронизации между устройствами служба опирается на `softbus` и `device_manager`, а для проверки прав вызывающего на `access_token`.

TODO
