#!/usr/bin/env bash
time=${1:-4h}
cd ~/nixconf || exit 1
shutdown "$time" &
(nfu || test -n "$(git status --porcelain)" || test -f ~/nixconf/updateFailure.log) && update --force
sleep 15 || (
  shutdown -c
  exit 1
)
shutdown
