{...}: {
  imports = [
    ../../common-users.nix
  ];

  # Run akijowski's systemd user manager at boot so user services
  # (opencode-web, sops-nix) are always on without a login session.
  users.users.akijowski.linger = true;

  home-manager.users.akijowski = ./akijowski.nix;
}
