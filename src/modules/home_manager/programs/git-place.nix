/**
  `git place`: clones into ~/dev/work or ~/dev/private/<owner>, sorted into categories, and moves
  repositories between categories. `git clone <url>` with nothing else is routed through it in zsh,
  and the shell follows into the new directory. `git clone` with options or a directory, or without a
  terminal, clones where git would and is recorded too. Anything else reaches git untouched, and
  `command git clone` always does. Clone and move record each repository in a manifest in the assets
  checkout, so `git place sync` gives every machine the same dev tree. `git place remove` deletes a
  repository together with its entry once all of its work is pushed, and the shell leaves the deleted
  directory. Every manifest change is committed in the assets checkout, without pushing.

  `concept-link` keeps each repository's .concept folder in Nextcloud and leaves a symlink in the
  repository, so concepts follow to every machine without being committed. `concept-link add` does
  the same for any other folder in the dev tree.
*/
{ pkgs, config, ... }:

{
  home.packages = [
    (import ../../../packages/git-place {
      inherit pkgs;
      manifest = "${config.assets.checkout}/dev/repos.tsv";
    })
    (import ../../../packages/concept-link { inherit pkgs; })
  ];

  programs.zsh.initContent = ''
    git() {
      if { [[ $1 == clone && $# -eq 2 && $2 != -* ]] || [[ $1 == place && ( $2 == clone || $2 == move ) ]] } && [[ -t 0 ]]; then
        local dir
        if [[ $1 == clone ]]; then
          dir=$(command git-place clone "$2") || return
        else
          dir=$(command git-place "''${@:2}") || return
        fi
        cd "$dir"
      elif [[ $1 == place && $2 == remove && -t 0 ]]; then
        local dir
        dir=$(command git-place "''${@:2}") || return
        [[ -d $PWD ]] || cd "$dir"
      elif [[ $1 == clone ]]; then
        command git-place clone-here "''${@:2}"
      else
        command git "$@"
      fi
    }
  '';
}
