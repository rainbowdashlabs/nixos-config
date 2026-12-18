{ pkgs }:
pkgs.writeShellApplication {
  name = "concept-link";
  runtimeInputs = with pkgs; [
    git
    coreutils
    findutils
  ];
  text = builtins.readFile ./concept-link.sh;
}
