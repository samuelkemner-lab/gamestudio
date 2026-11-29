#!/bin/bash
# Runs the headless test suite and fails on a FAIL *or* a script error (Godot keeps going after a
# runtime error inside a test function, so "RESULT: PASS" alone can hide a crash).
G=${GODOT:-godot}
cd "$(dirname "$0")/.."
out=$(timeout 600 "$G" --headless --path . -s tests/run_tests.gd 2>&1)
echo "$out" | grep -E "FAIL|SCRIPT ERROR|Parse Error|RESULT"
if echo "$out" | grep -qE "SCRIPT ERROR|Parse Error"; then
	echo "RESULT: FAIL (script error)"
	exit 1
fi
echo "$out" | grep -q "RESULT: PASS"
