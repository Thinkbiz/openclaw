#!/bin/sh
# Entrypoint for openclaw-gateway.
# If TAILSCALE_AUTHKEY is set: start tailscaled (userspace), join tailnet, then run the gateway.
# Otherwise: run the gateway only.
set -e

if [ -z "${TAILSCALE_AUTHKEY:-}" ]; then
  exec "$@"
fi

STATE_DIR="${TS_STATE_DIR:-/home/node/.tailscale}"
mkdir -p "$STATE_DIR"

# Userspace networking: no TUN device or privileged mode required.
tailscaled --statedir="$STATE_DIR" --tun=userspace-networking &

# Wait for tailscaled socket to be ready (default path /var/run/tailscale/tailscaled.sock)
for i in 1 2 3 4 5 6 7 8 9 10; do
  if [ -S /var/run/tailscale/tailscaled.sock ]; then
    break
  fi
  sleep 1
done

TS_UP_ARGS="--authkey=$TAILSCALE_AUTHKEY --accept-dns=false"
if [ -n "${TAILSCALE_HOSTNAME:-}" ]; then
  TS_UP_ARGS="$TS_UP_ARGS --hostname=$TAILSCALE_HOSTNAME"
fi

tailscale up $TS_UP_ARGS
if [ -n "${TAILSCALE_HOSTNAME:-}" ]; then
  tailscale set --hostname="$TAILSCALE_HOSTNAME"
fi

exec "$@"
