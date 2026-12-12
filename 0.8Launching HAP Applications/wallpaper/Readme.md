
`wallpaper_service` — системная служба (SA `3705`), которая хранит обои рабочего стола и экрана блокировки и отдаёт их приложениям. `SceneBoard` получает обои через `@ohos.wallpaper` (`getImage`). Если обои пользователя не заданы, служба возвращает обои по умолчанию из `/system/etc/wallpaperdefault.jpeg` и `/system/etc/wallpaperlockdefault.jpeg`. Без службы нижний слой `SceneBoard` (`SCBWallpaper`) остаётся чёрным, а `SceneBoard` пишет в лог `getWallpaper error`.

Службу запускает init при загрузке системы по конфигу `/system/etc/init/wallpaperservice.cfg` (`sa_main` с профилем `/system/profile/wallpaper_service.json`). 

Для декодирования картинки в процессе `SceneBoard` нужны плагины `image_framework` (группа `image_plugins`). Без них `ImageSource::CreatePixelMap` возвращает ошибку `62980118`, и в логе появляется `No extended decoder available`.

Для сборки `wallpaper` используйте команду `./make.sh wallpaper` в контейнере.

Проверка после загрузки:

```bash
H "pidof wallpaper_service"
H "hidumper -s 3705 -a '-all'"
```
