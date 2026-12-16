{
  pkgs,
  lib,
  ...
}: {
  home.username = "akijowski";
  home.homeDirectory = "/home/akijowski";

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      side-by-side = true;
      hyperlinks = true;
    };
  };

  # fzf is enabled system-wide
  # however, home-manager will override the zshrc
  # so we enable fzf and zsh integration here
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.git = {
    enable = true;
    package = pkgs.gitFull;
    settings = {
      init.defaultBranch = "main";
      user.name = "Adam Kijowski";
      user.email = "agkijow@gmail.com";
      user.signingkey = "ssh-rsa
      AAAAB3NzaC1yc2EAAAADAQABAAACAQCaffhxx0RUun65sdQ8GKX5BNK7RX8nwWvLveIoSrFvuf+opP6T1E2woHidqdyoCvrbSl7StSsAqYgiQIcQZrfCzzixI6owMRZ4si8LqPVPWA4KwZgkV/gvGXkdVus//zT8ghWn0C0GO6+LCk9VTjeCmr/ebgVCv5RFNZgPEwOSpg7CUHgm6cSKotDyMwRZEHsioeOYLN6qHHgTKThZK3ZfavbK+5Ht6KM2CRgO2lWsQbtGcoUdl/KkzVWfmTZWF+weTyDMbJz1Exx5fT6+zTl/UI69tK35NV1YjwMTnBT+Emv3F5UV5aammnDIXigTNqp6Lg6t4LkwYSCfccYfA8nvlUAQSOCYOY/8VrIEVRAi/pAzXemL2oegReDMbajgcFDNHARFSAWvYpDsmicckNO3o5Soep5aedIQzapq9m7xLmnXvUYmFx0LXhz8jVJk/Mda4MLRcaP/pTHrHtq0OLaYWN/qtWQ50ZRANjwaKCRYQcN+5cOLdgkhRh5g9vAdsk5il0Lmi4m890eUMZGTZaO7ao8pZo8XTM3uO3bbqf+PkRU2WfD/CDNPDJZxLyrcJXl1WLjclkK3Z8EcXcSJTLpnqqClDaEiots5jQOCC6u7lbup/mLRUcm5+d6/RB6w867tMCsFcCFP3ejlRYexdpi6U52Zg2A8vSxTWJeHwKgxEQ==";
    };
  };

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      add_newline = true;
      cmd_duration = {
        min_time = 500;
      };
      directory = {
        fish_style_pwd_dir_length = 2;
      };
    };
  };

  programs.zsh = {
    enable = true;
    syntaxHighlighting.enable = true;
    oh-my-zsh = {
      enable = true;
      plugins = ["git" "sudo"];
    };
  };

  programs.direnv = {
    enable = true;
    enableBashIntegration = true;
    enableZshIntegration = true;
    config = {
      global = {
        warn_timeout = "3m";
      };
    };
  };

  home.packages = lib.mkBefore [
    pkgs.go-task
  ];

  programs.home-manager.enable = true;
}
