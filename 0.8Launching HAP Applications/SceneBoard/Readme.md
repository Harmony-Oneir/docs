# SceneBoard

SceneBoard — системный компонент оконной подсистемы OpenHarmony, который координирует отображение экранов, окон и системного интерфейса. Он служит средой для системных компонентов, таких как рабочий стол, обои, экран блокировки и System UI, и управляет расположением окон, их иерархией и взаимодействием с экранами. SceneBoard рассчитан на разные типы устройств, включая телефоны, планшеты и ПК.
SceneBoard является HAP приложением, поэтому для сборки потребуется докер контейнер [HAP assembly](https://github.com/Harmony-Oneir/docs/tree/main/02.Build%20environment/HAP%20assembly). SceneBoard зависит от системных интерфейсов, которые недоступны обычным пользовательским приложениям. Поэтому для его сборки потребуется расширенный набор SDK (см. детали в `HAP assembly`).

# Сборка

Для сборки SceneBoard под Desktop (`2in1`) используйте следующую команду:

```bash
docker run --rm -it \
  -v ohos-sdk:/sdk \
  -v $TREE/foundation/window/window_scene_board:/project \
  -v $PWD/out:/out \
  hap-builder --sdk 7.0-Release --full --module pc_sceneboard \
    --pre 'node hvigor/update-sdk-interface.js $OHOS_SDK_PATH'
```

Результат сборки:

```
Готовые пакеты:
    ./product/pc/build/default/outputs/default/pc_sceneboard-default-signed.hap
    ./product/pc/build/default/outputs/default/pc_sceneboard-default-unsigned.hap
>>> Скопировано в /out

```
