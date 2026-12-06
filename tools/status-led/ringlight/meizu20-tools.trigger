#!/bin/sh
# SPDX-License-Identifier: GPL-3.0-or-later
# Upgrade = binary swap WITHOUT process restart (r15 lesson: three shake
# threshold rounds shipped while PID 50537 kept running the r10 binary).
# This package touches /usr/bin only for its own binaries, so restart the
# shake daemon whenever they land. daemon-reload first: the package also
# ships unit files, and PID 1 keeps stale in-memory defs without it.
systemctl daemon-reload 2>/dev/null || true
systemctl try-restart ringlight-sensor.service 2>/dev/null || true
# prox-guard is a USER unit (single-user device: uid 10000). Restart only
# when enabled, so fresh sessions keep the preset's say.
RUNDIR=/run/user/10000
if [ -d "$RUNDIR" ]; then
	XDG_RUNTIME_DIR=$RUNDIR systemctl --user daemon-reload 2>/dev/null || true
	if [ "$(XDG_RUNTIME_DIR=$RUNDIR systemctl --user is-enabled prox-guard.service 2>/dev/null)" = enabled ]; then
		XDG_RUNTIME_DIR=$RUNDIR systemctl --user try-restart prox-guard.service 2>/dev/null || true
	fi
fi
exit 0
