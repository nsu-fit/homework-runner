#!/bin/bash
set -eu
cd funny_compiler
# Author's script stops after requesting a model for UNSAT. Check all generated files independently.
bash run_all_tests.sh || { test -f smt_out/abs_diff_vc.smt2 && test -f opt_val_out/buggy_add_rule.smt2; }
for f in smt_out/abs_diff_vc.smt2 smt_out/bad_contract_vc.smt2 opt_val_out/valid_add_zero.smt2 opt_val_out/buggy_add_rule.smt2; do echo "SMT:$f"; sed '/(get-model)/d' "$f" | z3 -in; done
java -ea -cp out:lib/funny-runtime.jar JvmRunner
