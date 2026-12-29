#!/bin/bash
# The one background task for the native run: feeders plus milestone events. Each stdout line is an event.
# Needs a running server (scripts/native.sh server) whose pid is in runner.pid. Stops when the server does; stops its feeders when stopped.
cd "$(dirname "$0")/.."
touch .hold   # siloline.py only feeds; native_events.py does the launch, so no false "unassisted" row lands in data/milestones.json
scripts/keepbusy.sh > keepbusy.log 2>&1 & k=$!
scripts/shuttle.sh > /dev/null 2>&1 & s=$!
trap 'kill $k $s 2>/dev/null' EXIT
trap 'exit 0' TERM INT
while kill -0 "$(cat runner.pid)" 2>/dev/null; do
  .venv/bin/python scripts/native_events.py 2>&1 | tail -3
  sleep 15
done
echo "SERVER STOPPED"
