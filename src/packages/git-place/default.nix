{
  pkgs,
  manifest ? "",
}:
pkgs.writeShellApplication {
  name = "git-place";
  runtimeInputs = with pkgs; [
    git
    fzf
    coreutils
    findutils
    gnused
    gawk
    gnugrep
    (import ../concept-link { inherit pkgs; })
  ];
  text = ''
    GIT_PLACE_MANIFEST=''${GIT_PLACE_MANIFEST:-${manifest}}
  '' + builtins.readFile ./git-place.sh;
}
