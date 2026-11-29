
# Как пользоваться

```bash
cd hap-builder
docker build -t hap-builder \
  --build-arg CLT_VERSION=26.0.0.621 \
  --build-arg NODE_VERSION=22.14.0 .

docker run --rm -it \
  -v ohos-sdk:/sdk \
  -v ~/keys:/keys:ro \
  -v $TREE/foundation/window/window_scene_board:/project \
  -v $PWD/out:/out \
  hap-builder --sdk 6.1-Release --key mykey --module pc_sceneboard
```
Версия SDK: `--sdk 6.1-Release` (или `6.0-Release`, `5.1.0-Release`). При первом запуске набор скачается с зеркала Huawei (качается 2,5 ГБ, на диске 3,7 ГБ) и останется в томе `ohos-sdk`.

Свой SDK: `--sdk-url <АДРЕС>` берёт архив по вашему адресу, `--sdk-dir <ПУТЬ>` — уже распакованный каталог.

Ключ подписи: `--key mykey` берёт каталог `~/keys/mykey` с файлами `*.p12`, `*.cer` (или `*.pem`), `*.p7b` и `sign.conf`:
```
KEY_ALIAS="..."
KEY_PWD="..."
KEYSTORE_PWD="..."
```

Без `--key` подпись остаётся той, что задана в самом проекте.

* Остальное: `--product`, `--mode debug`, `--pre команда', `--list`, `--shell`; полный список покажет `--help`.
