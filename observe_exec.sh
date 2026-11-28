#!/bin/sh

set -eu

PID=$1
PROC="/proc/$PID"

BEFORE_EXE=$(readlink "$PROC/exe")

echo "=== Before execve ==="

readlink "$PROC/exe"
readlink "$PROC/ns/pid"
cat "$PROC/cgroup"
cat "$PROC/maps" > /tmp/before.maps

while :; do
    CURRENT_EXE=$(readlink "$PROC/exe") || exit 1

    if [ "$CURRENT_EXE" != "$BEFORE_EXE" ]; then
        break
    fi

    sleep 0.1
done

echo "=== After execve ==="

readlink "$PROC/exe"
readlink "$PROC/ns/pid"
cat "$PROC/cgroup"
cat "$PROC/maps" > /tmp/after.maps

echo "=== Memory map diff ==="

diff -u /tmp/before.maps /tmp/after.maps
