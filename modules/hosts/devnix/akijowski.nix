{
  config,
  pkgs,
  ...
}: {
  imports = [
    ../../home-manager/base.nix
    ../../home-manager/llm.nix
    ../../home-manager/opencode-web.nix
  ];

  programs.zsh.envExtra = ''
    export OP_SERVICE_ACCOUNT_TOKEN=$(cat ${config.sops.secrets.onepass_svc_acct_nixos.path})
    export GH_TOKEN=$(cat ${config.sops.secrets.gh_token.path})
  '';

  programs.vscode = {
    enable = true;
    package = pkgs.vscode;
    profiles.default.extensions = with pkgs.vscode-extensions; [
      hashicorp.terraform
    ];
  };

  programs.gh = {
    enable = true;
    settings = {
      git_protocol = "ssh";
    };
  };

  sops = {
    age.keyFile = "${config.home.homeDirectory}/.config/sops/age/keys.txt";
    age.generateKey = false;
    defaultSopsFile = ../../../secrets/secrets.yaml;
    secrets = {
      onepass_svc_acct_nixos = {format = "yaml";};
      gh_token = {format = "yaml";};
    };
  };

  home.packages = [
    pkgs.devenv
    #pkgs.secretspec
  ];

  home.stateVersion = "25.11";
}
