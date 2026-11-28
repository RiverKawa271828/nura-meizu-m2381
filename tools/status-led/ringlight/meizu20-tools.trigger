#!/bin/sh
# Upgrade = binary swap WITHOUT process restart (r15 lesson: three shake
# threshold rounds shipped while PID 50537 kept running the r10 binary).
# This package touches /usr/bin only for its own binaries, so restart the
# shake daemon whenever they land.
systemctl try-restart ringlight-sensor.service 2>/dev/null || true
exit 0
