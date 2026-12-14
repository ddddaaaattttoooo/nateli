#!/bin/sh
# ly's logout_cmd (runs as root once a session has ended). ly reads the session list only when it starts:
# after a desktop was installed or removed (nateli-ctl leaves /run/nateli-ly-refresh), restart ly so
# the login screen lists it. Detached: the restart ends ly, and with it this script. ly runs this
# from a folder that may be gone, so cd / and give sv the full service path.
[ -e /run/nateli-ly-refresh ] || exit 0
rm -f /run/nateli-ly-refresh
cd / && setsid sh -c 'sleep 1; sv restart /var/service/ly' >/dev/null 2>&1 </dev/null &
