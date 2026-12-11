/**
  NetworkManager, the nftables firewall, and `.local` names over mDNS.

  Tailscale's MagicDNS takes over `/etc/resolv.conf` and does not forward `.local` names to the
  LAN's DNS server, since that suffix belongs to mDNS. Avahi with nss-mdns resolves them directly
  on the LAN instead (`homeassistant.local`, for example), independent of which DNS server is set.
*/
{ ... }:

{
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };

  networking = {
    networkmanager.enable = true;
    nftables.enable = true;
    firewall = {
        enable = true;
        allowedTCPPorts = [ 3000 ];
    };
  };
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
}
