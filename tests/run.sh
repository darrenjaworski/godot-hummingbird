#!/usr/bin/env bash
# Runs every test scene at once. Passes only if it ends with "EVERY TEST PASSED".
set -uo pipefail
cd "$(dirname "$0")/.."
godot=${GODOT:-godot}
logs=$(mktemp -d)
for scene in tests/*_test.tscn; do
	name=$(basename "$scene" .tscn)
	"$godot" --headless --path . --quit-after 12000 "res://$scene" >"$logs/$name.log" 2>&1 &
done
wait
failed=0
for log in "$logs"/*.log; do
	if grep -q "^ALL TESTS PASSED" "$log" && ! grep -qE "^(FAIL|SCRIPT ERROR|ERROR|WARNING)" "$log"; then
		echo "$(basename "$log" .log): $(grep -c '^ok' "$log") checks passed"
	else
		failed=1
		echo "$(basename "$log" .log): FAILED"
		grep -vE "^ok|^$|^Godot" "$log"
	fi
done
[ $failed = 0 ] && echo "EVERY TEST PASSED"
exit $failed
