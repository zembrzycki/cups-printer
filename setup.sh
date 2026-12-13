#!/usr/bin/env bash
# Rebuilds the CUPS AirPrint server on netinfo (Docker, host Avahi).
# Run as a normal user in the docker group:  bash setup.sh
# Safe to re-run: it never overwrites an existing .env.

# ======================= SETTINGS =======================
PROJ_DIR="$HOME/docker/cups"
IMAGE="chuckcharlie/cups-avahi-airprint:latest"
CONTAINER="cups"
CUPS_ADMIN="David"
TZ_NAME="America/New_York"

QUEUE="LaserJet01"
DESCRIPTION="HP LaserJet 1320n"
PRINTER_IP="10.10.10.5"
PRINTER_PORT="9100"
DRIVER="drv:///hp/hpcups.drv/hp-laserjet_1320n.ppd"
# ========================================================

set -eu

command -v docker >/dev/null || { echo "docker not found"; false; }
systemctl is-active --quiet avahi-daemon || { echo "host avahi-daemon is not running (apt install avahi-daemon)"; false; }

mkdir -p "$PROJ_DIR/config"
cd "$PROJ_DIR"

# --- .env (admin password, never committed) ---
if [ ! -f .env ]; then
  printf "CUPS admin password for %s: " "$CUPS_ADMIN"
  read -r -s PW
  echo
  printf 'CUPSPASSWORD=%s\n' "$PW" > .env
  unset PW
fi
sudo chown root:root .env
sudo chmod 600 .env

# --- compose file ---
cat > docker-compose.yml <<YML
services:
  cups:
    image: ${IMAGE}
    container_name: ${CONTAINER}
    restart: unless-stopped
    network_mode: host
    environment:
      - CUPSADMIN=${CUPS_ADMIN}
      - CUPSPASSWORD=\${CUPSPASSWORD}
      - USE_HOST_AVAHI=true
      - TZ=${TZ_NAME}
    volumes:
      - ./config:/config
      - /run/dbus:/run/host-dbus:ro
YML

sudo docker compose up -d

# --- wait for CUPS to answer ---
printf "Waiting for CUPS"
n=0
until sudo docker exec "$CONTAINER" lpstat -h localhost:631 -r >/dev/null 2>&1; do
  n=$((n+1))
  [ "$n" -le 30 ] || { echo " timed out. Check: sudo docker logs $CONTAINER"; false; }
  printf "."
  sleep 2
done
echo " up"

# --- create the queue (asks for the CUPS admin password once) ---
# -E enables and accepts; shared so it is advertised over AirPrint.
# -U is required: container root is not in lpadmin.
sudo docker exec -it "$CONTAINER" lpadmin -h localhost:631 -U "$CUPS_ADMIN" \
  -p "$QUEUE" -E \
  -v "socket://${PRINTER_IP}:${PRINTER_PORT}" \
  -m "$DRIVER" \
  -D "$DESCRIPTION" \
  -o printer-is-shared=true

echo
sudo docker exec "$CONTAINER" lpstat -h localhost:631 -p -v
echo
echo "Done. Web UI: http://$(hostname):631"
echo "Do not use 'docker logs' casually: the admin password can appear in it."
