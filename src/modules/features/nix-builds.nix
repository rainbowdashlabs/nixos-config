/**
  Keeps local Nix builds from taking over the machine.

  At most four derivations build in parallel, each with six build threads. Without this, Nix starts
  one job per CPU thread and every job uses all threads.

  The daemon, and with it every build, gets a soft memory limit of 40 % of the RAM. Above it the
  kernel throttles the builds and swaps their memory out before touching the desktop. It is a soft
  limit on purpose: a hard `MemoryMax` would OOM-kill compilers and make large packages unbuildable.
  Builds also run with batch CPU scheduling and idle IO priority, so interactive work comes first.
*/
{ ... }:

{
  nix.settings = {
    max-jobs = 4;
    cores = 6;
  };

  nix.daemonCPUSchedPolicy = "batch";
  nix.daemonIOSchedClass = "idle";

  systemd.services.nix-daemon.serviceConfig.MemoryHigh = "40%";
}
