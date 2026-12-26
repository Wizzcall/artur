#!/bin/sh
# Color3 n'existe pas hors de Roblox : copie de Config avec un Color3 factice.
cd "$(dirname "$0")" || exit 1
{ echo 'local Color3 = { fromRGB = function() return 0 end }'; cat ../src/shared/Config.luau; } > config_stub.luau
"${LUAU:-luau}" run.luau; code=$?
rm -f config_stub.luau
exit $code
