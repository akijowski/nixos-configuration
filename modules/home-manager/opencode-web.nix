{config, ...}: {
  # --- OpenCode Web Service --- #
  # Always-on OpenCode server exposed to the tailnet via a manually-run
  # `tailscale serve` (like llama-swap on the llm host).
  # tailscale serve --service=svc:opencode --https=443 --bg 4096
  # Runs as a user service, so it depends on users.users.akijowski.linger
  # (see hosts/devnix/users.nix) to be active at boot without a login session.
  programs.opencode.web = {
    enable = true;
    environmentFile = config.sops.templates."opencode-web.env".path;
  };

  # Runs as akijowski because opencode's config and state live in the home
  # directory. TODO: move to a dedicated non-wheel service user so a
  # compromise of this remote API cannot reach sudo; NoNewPrivileges blocks
  # that escalation path in the meantime.
  systemd.user.services.opencode-web = {
    # The env file is provisioned by the sops-nix user service at boot.
    Unit = {
      After = ["sops-nix.service"];
      Wants = ["sops-nix.service"];
    };
    Service = {
      NoNewPrivileges = true;
    };
  };

  sops.secrets.opencode_svc_password = {format = "yaml";};

  # Rendered from the opencode_svc_password secret when sops-nix provisions
  # secrets, so the password never appears in the Nix store or unit files.
  sops.templates."opencode-web.env" = {
    content = ''
      OPENCODE_SERVER_PASSWORD=${config.sops.placeholder.opencode_svc_password}
    '';
  };
}
