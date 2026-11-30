{ pkgs, ... }:

{
  programs.zsh = {
    enable = true;
    autocd = true;

    autosuggestion.enable = true;

    history = {
      expireDuplicatesFirst = true;
    };

    plugins = [
      {
        name = "zsh-completions";
        src = "${pkgs.zsh-completions}/share/zsh/site-functions";
      }
    ];

    oh-my-zsh = {
      enable = true;
      plugins = [
        "gitfast"
        "git-extras"
        "gradle"
        "docker"
        "mvn"
        "python"
        "screen"
        "sublime"
        "sudo"
        "sdk"
        "pipenv"
        "rust"
        "docker-compose"
      ];
      theme = "robbyrussell";
      extraConfig = ''
        if [[ "$TERMINAL_EMULATOR" == JetBrains-JediTerm ]]; then
          zstyle ':omz:plugins:pipenv' auto-shell no
        fi
      '';
    };
    initContent = ''
    export GPG_TTY=$(tty)
    gpg-connect-agent updatestartuptts /bye >/dev/null
    PIPENV_VENV_IN_PROJECT=true
    '';
  };
}
