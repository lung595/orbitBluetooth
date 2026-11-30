#!/bin/sh
# Opens the 1:1 preview (live.qml) in a window, with mock devices: the bar
# popout's scene, the bar pill and a panel of events that start the effects.
# Extra arguments go to live.qml (reduce, or the check mode: shot <out.png> [reduce] [pill]).
# Needs Qt 6 and a DMS install for the Material Symbols font.
cd "$(dirname "$0")" || exit 1
# OpenGL, like render.sh: the black hole and the charging beam are shaders
QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl exec qml-qt6 -I imports live.qml -- "$@"
