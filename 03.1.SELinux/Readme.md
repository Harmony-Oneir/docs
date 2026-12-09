Ядро 6.6 уже собрано с поддержкой SELinux: `CONFIG_SECURITY_SELINUX=y`, модуль стоит в `CONFIG_LSM` и выбран по умолчанию, режим разработки (`DEVELOP`) позволяет работать в permissive. В [конфиге продукта](https://github.com/Harmony-Oneir/productdefine/blob/main/common/products/oneir.json) необходимо включить глобальный флаг `build_selinux`. 

`selinux_adapter` (раньше назывался `base/security/selinux`) — компонент OpenHarmony, который связывает SELinux ядра с остальной системой. Сам механизм контроля доступа живёт в ядре, а библиотека `libselinux` и компилятор политики — в `third_party/selinux` (`upstream SELinuxProject`). Всё, что зависит от OHOS, лежит в `selinux_adapter`.


Как это работает вместе: `init` вызывает `load_policy` и переходит в свой домен, `ueventd` и `init` ставят метки через `restorecon`, параметры и службы проверяются через checker-библиотеки, а `appspawn` запускает приложения в их домене через `hap_restorecon`. Флаг `build_selinux` включает эти вызовы в `init`, `samgr`, `appspawn` и других компонентах.


# Сборка selinux_adapter

Для сборки selinux adapter используйте команду `./make.sh selinux` в контейнере. Данная цель даёт только файлы политики и инструменты. Чтобы SELinux реально заработал, нужно ещё четыре вещи:

1. Ядро не должно его выключать. В cmdline не должно быть selinux=0.
2. init, собранный с `build_selinux=true`. Политику в ядро загружает именно init (через `libload_policy`) ещё до запуска служб. Для этого необходимо пересобрать цель `/oneir/make.sh --reload rootfs_init` после включения build_selinux [в конфиге продукта](https://github.com/Harmony-Oneir/productdefine/blob/main/common/products/oneir.json). Политика, файлы контекстов, утилиты и библиотеки собираются группой `selinux` (`selinux_adapter:selinux_group` и плагин `init selinuxadp`). Загрузку политики выполняет загружаемый плагин init `/system/lib64/init/libselinuxadp.z.so`. Если его нет в образе, init молча пропускает загрузку. Продукт вовремя сборки x64 собирается с `is_emulator`, поэтому загрузчик (`EMULATOR_MODE`) ищет не `policy.31`, а `/system/etc/selinux/targeted/policy/developer_policy`. В сценарий добавлена копия той же политики под этим именем. Кроме того, `restorecon` читает `ignore_cfg` из `/vendor/etc/selinux/`, туда положена копия файла.
3. Метки на файлах. Без xattr `security.selinux` все файлы на `rootfs` получат `unlabeled_t`. В `permissive` система загрузится, но службы не перейдут в свои домены (переход идёт по метке исполняемого файла), всё будет работать в домене init, и лог отказов будет бесполезен. **Штатно метки (`xattr security.selinux`) записываются в файловую систему при сборке образа по `file_contexts`**. Наш `ohos-image` этого пока не умеет, поэтому временно файлы размечаются при первой загрузке. В `/system/etc/init.cfg` добавлены две условные job:
* `post-fs-data && param:persist.oneir.selinux.relabel=1`: временно возвращает корню режим записи, размечает `/system`, `/vendor`, `/data` и остальные каталоги корня командой `restoreContentRecurse` (встроенная команда плагина `selinuxadp`), затем снова переводит корень в режим только для чтения;
* `boot && param:persist.oneir.selinux.relabel=1`: сбрасывает флаг `setparam persist.oneir.selinux.relabel 0`.
* Значение по умолчанию `persist.oneir.selinux.relabel=1` задано в `.para` продукта. При первой загрузке (и после каждой установки с ISO, когда `/data` чистая) разметка выполняется, флаг сохраняется в `/data`, и при следующих загрузках job больше не запускаются. Переразметить вручную: `param set persist.oneir.selinux.relabel 1` и перезагрузка.
4. Если в системе есть ранее собранные компоненты OpenHarmony их нужно пересобрать. 
