Приложение заметки. 

Для сборки используйте команду:

```bash
cd /mnt/ohos/OpenHarmony7

sudo docker run --rm -it \
  -v ohos-sdk:/sdk \
  -v ~/keys:/keys:ro \
  -v /mnt/ohos/OpenHarmony7:/mnt/ohos/OpenHarmony7 \
  -v /mnt/ohos/OpenHarmony7/oneir/hap-builder/out:/out \
  -e PROJECT=/mnt/ohos/OpenHarmony7/applications/standard/notes \
  hap-builder --sdk 7.0-Release --full --key oneir --module default
```
