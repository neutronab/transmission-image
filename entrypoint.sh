#!/bin/sh
set -eu
# with TRANSMISSION_INSTANCE the instance lives in /config/$TRANSMISSION_INSTANCE, otherwise in /config itself
dir=/config${TRANSMISSION_INSTANCE:+/$TRANSMISSION_INSTANCE}
mkdir -p "$dir"
cd "$dir"

{ cat settings.json /config/settings.json 2>/dev/null || :; printf '%s' "${TRANSMISSION_SETTINGS:-}"; } |
    jq -s 'add // {}' > settings.json.new
mv settings.json.new settings.json

exec transmission-daemon --foreground --config-dir "$dir" "$@"
