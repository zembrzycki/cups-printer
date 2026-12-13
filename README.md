# cups-printer

Working CUPS AirPrint server for an HP LaserJet 1320n, in Docker on a Debian host (netinfo).
Image: `chuckcharlie/cups-avahi-airprint`, using the host's avahi-daemon (`USE_HOST_AVAHI=true`).

## Rebuild

    bash setup.sh

It writes the compose file, asks for the admin password once (stored in `.env`),
starts the container, and creates the `LaserJet01` queue with the hpcups 1320n driver.
Settings are at the top of the script.

## Gotchas learned the hard way

- Run `lpadmin` inside the container with `-h localhost:631 -U <admin>`. Container root is not in `lpadmin` and gets "Forbidden".
- Use only the host avahi-daemon. A second responder in the container causes duplicate mDNS records.
- Keep the TLS cert in `/config/ssl`. A new cert makes iOS warn about a "different printer".
- `docker logs cups` can show the admin password in plain text.
- If AirPrint shows the printer but jobs fail with "Failed to Contact Printer", look at the wireless controller's mDNS cache first. See [docs/wlc-mdns.md](docs/wlc-mdns.md).

## Not in this repo

`.env`, `config/` (TLS private key, live CUPS state) and PPD files. The PPD is regenerated from the driver path in `setup.sh`.
