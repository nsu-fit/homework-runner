from pathlib import Path
import subprocess
from optimize import optimize
from validate_peephole import check

def ins(op, args, dst=None):
    value = {"op": op, "args": args}
    if dst is not None:
        value["dst"] = dst
    return value

def block(op, args):
    return [ins(op, args, "r"), ins("ret", ["r"])]

folder = Path("build/independent-smt")
cases = []
for name, op, args in [
    ("right_zero", "+", ["x", 0]),
    ("left_zero", "+", [0, "x"]),
    ("right_one", "*", ["x", 1]),
    ("left_one", "*", [1, "x"]),
]:
    before = block(op, args)
    after = optimize({"f": {"blocks": {"B0": before}}}, passes=("algebra",))["f"]["blocks"]["B0"]
    assert after[0]["op"] == "mov"
    cases.append((name, before, after, "unsat"))

before = [ins("+", ["x", 0], "t"), ins("*", ["t", 1], "u"),
          ins("+", ["u", 2147483647], "r"), ins("ret", ["r"])]
after = optimize({"f": {"blocks": {"B0": before}}}, passes=("algebra",))["f"]["blocks"]["B0"]
cases.append(("chain_overflow", before, after, "unsat"))
cases.append(("wrap_32bit", block("+", ["x", 4294967296]), block("mov", ["x"]), "unsat"))
cases.append(("signed_constant", block("+", ["x", -1]), block("+", ["x", 4294967295]), "unsat"))
cases.append(("wrong_add", block("+", ["x", 0]), block("+", ["x", 1]), "sat"))
cases.append(("wrong_mul", block("*", ["x", 0]), block("mov", ["x"]), "sat"))
cases.append(("wrong_chain", block("*", ["x", 2]), block("mov", ["x"]), "sat"))

for name, before, after, expected in cases:
    assert check(name, before, after, expected, folder), name
    emitted = folder / (name + ".smt2")
    output = subprocess.run(["z3", str(emitted)], check=True, text=True, capture_output=True).stdout.strip()
    assert output.splitlines()[0] == expected, (name, output)
    if expected == "sat":
        assert "#x" in output, (name, output)
    print("INDEPENDENT_PASS", name, expected)
print("INDEPENDENT_SUMMARY", len(cases), "passed")
