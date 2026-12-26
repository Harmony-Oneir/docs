# com.ohos.certmanager — системное приложение «Диспетчер сертификатов»
Это HAP с интерфейсом для управления сертификатами и учётными данными. Сам он ничего не хранит: всю работу выполняет служба cert_manager_service (SA `3512`, компонент `base/security/certificate_manager`), а приложение — её «лицо» для пользователя.

Для сборки используйте команду:

```
cd /mnt/ohos/OpenHarmony7

sudo docker run --rm -it \
  -v ohos-sdk:/sdk \
  -v ~/keys:/keys:ro \
  -v /mnt/ohos/OpenHarmony7:/mnt/ohos/OpenHarmony7 \
  -v /mnt/ohos/OpenHarmony7/oneir/hap-builder/out:/out \
  -e PROJECT=/mnt/ohos/OpenHarmony7/applications/standard/user_certificate_manager \
  hap-builder --sdk 7.0-Release --full --key oneir --module entry,CertManager
```
