#!/bin/sh
# Color3 n'existe pas hors de Roblox : copie de Config avec un Color3 factice.
# Quatre parts en même temps, puis leurs résultats additionnés. Échoue si une seule échoue.
cd "$(dirname "$0")" || exit 1
{ echo 'local Color3 = { fromRGB = function() return 0 end }'; cat ../src/shared/Config.luau; } > config_stub.luau
code=0; pids=
for n in 1 2 3 4; do
	{ echo "local PART, PARTS = $n, 4"; cat run.luau; } > "part_$n.luau"
	"${LUAU:-luau}" "part_$n.luau" > "part_$n.log" 2>&1 &
	pids="$pids $!"
done
for pid in $pids; do wait "$pid" || code=1; done
cat part_?.log | awk -F'\t' '/^SOMME/ { a[$1] += $2; b[$1] += $3; next } !seen[$0]++ { print } END { for (k in a) printf "%s : %.0f %%\n", substr(k, 7), 100 * a[k] / b[k] | "sort" }'
[ $code = 0 ] && echo "4 parts sur 4 : OK" || echo "ÉCHEC"
rm -f config_stub.luau part_?.luau part_?.log
exit $code
