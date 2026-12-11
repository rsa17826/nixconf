#!/usr/bin/env bash
set -eu
exec 7zz a -mx9 /tmp/build/launcher.zip ./launcher/*
