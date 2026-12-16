# DisplayPowerManagerService

`DisplayPowerManagerService` (в коде `DisplayPowerMgrService`) — системная служба подсистемы `powermgr`, которая отвечает за питание и яркость экрана. `PowerManagerService` решает, когда экран должен погаснуть или включиться, а эта служба выполняет решение и управляет яркостью.

**Исходники**: `base/powermgr/display_manager` (не путать с `foundation/window/window_manager`, где живёт `DisplayManagerService` для окон и экранов).
**SA ID**: `3308` (`DISPLAY_MANAGER_SERVICE_ID`).


Для сборки используйте `./make.sh displaymgr` в контейнере. 
