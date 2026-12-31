`resource_management` (`base/global/resource_management`) даёт библиотеку `libglobal_resmgr`, и через неё читают `resources.index` и ресурсы из HAP:

* **ArkUI** (`libace_compatible`) берёт через ResourceManager строки, цвета, медиа и `$r(...)` из ArkTS;
* **ability_runtime** при создании контекста приложения (`Context.resourceManager`) загружает ресурсы HAP;
* **bundle_framework** читает метки и иконки при установке (`bm install`).

# Сборка
Для сборки `resource_management` используйте команду `./make.sh resource_management` в контейнере.
