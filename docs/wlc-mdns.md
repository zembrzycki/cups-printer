# Wireless controller mDNS settings (Cisco C9800 EWC, IOS XE 17.15.3)

The CUPS container was fine. AirPrint was intermittent because the controller's
mDNS gateway cache dropped netinfo's SRV and A records (the PTR/TXT records stayed),
so the iPhone saw the printer but could not resolve host and port.

What fixed it:

    mdns-sd gateway
     active-query timer 1          ! default is 30 (minutes, range 1-120)

    wlan Orange
     mdns-sd gateway               ! WLAN mDNS mode = gateway

    mdns-sd flex-profile mdns-svc-policy
     wired-vlan-range 10
     wired-service-policy custom-policy
    ! referenced by default-flex-profile

Verify:

    show mdns-sd summary
    show mdns-sd cache type SRV | include netinfo
    show mdns-sd cache type A-AAA | include netinfo

With the 1-minute timer the gateway AP multicasts a PTR query every 60 s and netinfo
answers in ~30 ms, which refreshes the cache. Records held 11+ hours.

Untested: a phone left connected to Wi-Fi and asleep for hours.
`no wireless multicast link-local` is not available on this EWC.
Run `write memory` after changes.
