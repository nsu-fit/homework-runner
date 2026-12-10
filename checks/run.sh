set -eu
spin -V
sh examples/hw5/run.sh
for f in examples/hw5/logs/*txt; do
 case "$f" in *trail*) continue;; esac
 echo "=== $(basename "$f")"; grep -E 'errors:|states, stored|depth reached|acceptance cycle|assertion violated' "$f" || { head -10 "$f"; }
done
for f in examples/hw5/logs/*trail*txt; do echo "=== $(basename "$f")"; grep -E 'START OF CYCLE|trail ends|Error|error' "$f" | head -10 || true; done
