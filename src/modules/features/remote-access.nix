/**
  SSH into every host from anywhere, through Tailscale.

  `tailscaled` and OpenSSH are system services, so a host is reachable as soon as it has booted,
  without anyone logged in. Each host joins the tailnet once with `sudo tailscale up`; the state
  stays in `/var/lib/tailscale`. Machines that are started remotely need key expiry switched off in
  the Tailscale admin console, or they drop out of the tailnet after 180 days.

  The SSH port is opened only on the tailnet interface, so SSH is unreachable from the LAN and the
  internet. Login is by key only, for `nora` only; the key is the `nora` key from the 1Password SSH
  agent. Tailscale's UDP port is opened so peers can connect directly instead of through a relay.
*/
{ ... }:

{
  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ "nora" ];
    };
  };

  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 22 ];

  users.users.nora.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPTeHZrM+8Uu0aypGTa+ZuuaaaSlBSC4c332uHPv782T nora"
  ];
}
