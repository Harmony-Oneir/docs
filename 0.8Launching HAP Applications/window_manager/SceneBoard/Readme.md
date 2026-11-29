SceneBoard является графической оболочкой системы, которое представляет из себя HAP файл. В режиме SceneBoard в одном приложении собрано то, что раньше было несколькими отдельными системными приложениями:
* **рабочий стол (лаунчер)**: значки приложений, сетка, папки;
* **панели**: строка состояния, док или навигационная панель;
* **центр уведомлений и пункт управления** (быстрые переключатели);
* **экран блокировки**;
* **список недавних задач** (переключение между приложениями);
* **оконный менеджер в прямом смысле**: размещение окон, рамки и заголовки, анимации открытия и закрытия, разделение экрана, многооконный режим на ПК.

В классическом режиме это были отдельные HAP: `com.ohos.launcher` (рабочий стол), `com.ohos.systemui` (панели, уведомления), а окнами управлял нативный WMS. SceneBoard объединил их в одно приложение, которое одновременно рисует оболочку и через `SceneSessionManager` управляет окнами всех остальных приложений. Отсюда и название: он показывает каждое окно приложения как «сцену» в своём интерфейсе.

Скачать SceneBoard:

```bash
cd foundation/window 
git clone -b OpenHarmony-7.0-Release --depth 1 https://gitcode.com/openharmony/window_scene_board
```

Сборка из [контейнера](https://github.com/Harmony-Oneir/docs/tree/main/02.Build%20environment/HAP%20assembly) :

```bash
docker run --rm -it \
  -v ohos-sdk:/sdk \
  -v /mnt/ohos/OpenHarmony7:/mnt/ohos/OpenHarmony7 \
  -e PROJECT=/mnt/ohos/OpenHarmony7/foundation/window/window_scene_board \
  hap-builder --sdk 7.0-Release --shell
```
