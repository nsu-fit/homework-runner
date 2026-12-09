set -eu
NuSMV verification/request_response.smv > /tmp/result
cat /tmp/result
test "$(grep -c '^-- specification .* is true' /tmp/result)" -eq 5
test "$(grep -c '^-- specification .* is false' /tmp/result)" -eq 1
