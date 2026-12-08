Ядро 6.6 уже собрано с поддержкой SELinux: `CONFIG_SECURITY_SELINUX=y`, модуль стоит в `CONFIG_LSM` и выбран по умолчанию, режим разработки (`DEVELOP`) позволяет работать в permissive. В [конфиге продукта](https://github.com/Harmony-Oneir/productdefine/blob/main/common/products/oneir.json) необходимо включить глобальный флаг `build_selinux`. 

`selinux_adapter` (раньше назывался `base/security/selinux`) — компонент OpenHarmony, который связывает SELinux ядра с остальной системой. Сам механизм контроля доступа живёт в ядре, а библиотека `libselinux` и компилятор политики — в `third_party/selinux` (`upstream SELinuxProject`). Всё, что зависит от OHOS, лежит в `selinux_adapter`.


Как это работает вместе: `init` вызывает `load_policy` и переходит в свой домен, `ueventd` и `init` ставят метки через `restorecon`, параметры и службы проверяются через checker-библиотеки, а `appspawn` запускает приложения в их домене через `hap_restorecon`. Флаг `build_selinux` включает эти вызовы в `init`, `samgr`, `appspawn` и других компонентах.


# Сборка selinux_adapter

Для сборки selinux adapter используйте команду `./make.sh selinux` в контейнере. Данная цель даёт только файлы политики и инструменты. Чтобы SELinux реально заработал, нужно ещё четыре вещи:

1. Ядро не должно его выключать. В cmdline не должно быть selinux=0.
2. init, собранный с `build_selinux=true`. Политику в ядро загружает именно init (через `libload_policy`) ещё до запуска служб. Для этого необходимо пересобрать цель `/oneir/make.sh --reload rootfs_init` после включения build_selinux [в конфиге продукта](https://github.com/Harmony-Oneir/productdefine/blob/main/common/products/oneir.json) 
3. Метки на файлах. Без xattr `security.selinux` все файлы на `rootfs` получат `unlabeled_t`. В `permissive` система загрузится, но службы не перейдут в свои домены (переход идёт по метке исполняемого файла), всё будет работать в домене init, и лог отказов будет бесполезен.
4. Если в системе есть ранее собранные компоненты OpenHarmony их нужно пересобрать. 
