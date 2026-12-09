set -eu
test -f ReportHW5.md
echo 'Independent reconstruction of the transition system described in the report; no original SMV file is present.'
for wait in TRUE FALSE; do
  cat >/tmp/model.smv <<EOF
MODULE main
VAR phase : {idle, request, ack, error};
ASSIGN
  init(phase) := idle;
  next(phase) := case
    phase = idle : request;
    phase = request & $wait : {request, ack};
    phase = request : ack;
    phase = ack : idle;
    TRUE : error;
  esac;
LTLSPEC G (phase != error)
LTLSPEC G (phase = idle -> X (phase = request))
LTLSPEC G (phase = ack -> X (phase = idle))
LTLSPEC G (phase = request -> F (phase = ack))
CTLSPEC AG (phase = request -> EF (phase = ack))
EOF
  echo "allow_wait=$wait"
  NuSMV /tmp/model.smv >/tmp/result
  cat /tmp/result
  if [ "$wait" = TRUE ]; then
    test "$(grep -c '^-- specification .* is false' /tmp/result)" -eq 1
    test "$(grep -c '^-- specification .* is true' /tmp/result)" -eq 4
  else
    test "$(grep -c '^-- specification .* is true' /tmp/result)" -eq 5
  fi
done
