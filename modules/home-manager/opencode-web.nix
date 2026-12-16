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
  # directory. Plan to move to a dedicated non-wheel service user — the
  # gaps it closes and the implementation steps: opencode-web-hardening.md.
  # NoNewPrivileges blocks sudo escalation from the remote API in the meantime.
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

  # --- Pairing new devices (mobile app, browsers) --- #
  # `opencode pair` cannot target this server: it is hardwired to opencode's
  # background service (disabled below) and only renders a QR code when the
  # server advertises a non-loopback URL — which it never does, since
  # tailscale serve is an external reverse proxy it knows nothing about.
  # Pair manually instead. On the host:
  #   PASS=$(cut -d= -f2 ~/.config/sops-nix/secrets/rendered/opencode-web.env)
  #   curl -s -X POST -u "opencode:$PASS" http://127.0.0.1:4096/api/pair
  # returns {"code":"...","expires_in":300}; then on the new device open
  # https://opencode.tail1936d9.ts.net/auth/connect/<code> (or enter the code
  # in the mobile app). Codes are minted per-server, single-use, and expire
  # within minutes; the resulting session token lasts up to 400 days. The web
  # UI at the same Tailscale URL can also pair further devices on its own.

  # --- Disable opencode's auto-resurrecting background service --- #
  # Any plain `opencode` command (e.g. the TUI over SSH) otherwise auto-starts
  # an unsupervised `opencode serve --service` daemon (default port 0xC0DE =
  # 49374, its own random password in this file, no systemd, no linger) that
  # would run alongside this instance and share the same opencode.db.
  # Disabled, the CLI runs standalone instead. Heads-up: the `opencode
  # service set|unset` commands rewrite this file at runtime, and such
  # changes are reverted on the next home-manager activation. The
  # auto-generated `password` key is deliberately not pinned; re-enabling the
  # service makes opencode generate a fresh one.
  home.file."${config.xdg.configHome}/opencode/service.json".text = ''
    {"disabled":true}
  '';
}
