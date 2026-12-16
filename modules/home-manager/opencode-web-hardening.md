# Hardening `opencode-web` with a dedicated service user

**Status:** Planned — not started.
**Last reviewed:** 2026-12-16, against NixOS 27.05 (nixpkgs `e713fda`) and the pinned
Mic92/sops-nix fork (`d5abe5e5`). Option names below were checked against those pins.
**Supersedes:** the `TODO` comment in [opencode-web.nix](opencode-web.nix).

## What exists today

- A systemd **user** unit `opencode-web` runs `opencode serve` as **akijowski** on
  `127.0.0.1:4096` ([opencode-web.nix](opencode-web.nix)), kept up at boot by
  `users.users.akijowski.linger` ([../hosts/devnix/users.nix](../hosts/devnix/users.nix)).
- The password comes from a **user-level** sops template rendered to
  `~/.config/sops-nix/secrets/rendered/opencode-web.env` (user tmpfs, mode `0400`,
  owned by akijowski).
- Exposure is manual: `sudo tailscale serve --service=svc:opencode --https=443 --bg 4096`
  (tailnet-only; persisted in tailscaled state across reboots, but not declarative).
- The TUI over SSH runs as akijowski in standalone mode and **shares the same state**
  (`~/.local/share/opencode/opencode.db`) as the remote server.
- Hardening is `NoNewPrivileges` only.

## Gaps this plan closes

1. **Compromise of the remote API ≈ root.** The server runs as `akijowski`, who is in
   `wheel`. opencode is a genuine attack surface: tailnet-exposed HTTP API, agent code
   execution, node runtime, MCP/plugins. Any RCE in it yields a shell for a sudoer.
   A dedicated non-wheel service user bounds the blast radius to that user's state.
2. **The decrypted password is readable by every process of the interactive user.**
   Because of linger, the user-level sops service keeps the rendered env file in the
   user's `$XDG_RUNTIME_DIR` secrets mount 24/7; any of akijowski's processes — the TUI,
   any shell, any tool, any other user service — can read the server password. A
   system-level sops secret with `owner = "opencode"` makes the rendered file readable
   only by the service user and root.
3. **The remote server and the interactive TUI share identity and state.** Same
   account, same session DB, same config dir: a bug in the remote API can read or modify
   the interactive user's session history and opencode configuration. Separate users and
   separate state separate the two.
4. **No real sandbox.** Today the unit inherits the full user environment (home fully
   readable/writable, no namespace or syscall restrictions) beyond `NoNewPrivileges`.
   A system unit gets `ProtectSystem`/`ProtectHome`/`PrivateTmp`/`Restrict*`/
   `CapabilityBoundingSet` for free.
5. **Always-on is tied to a login-capable user.** Linger means the whole user manager
   (11 enabled user units at last check, including the sops user service holding
   decrypted secrets) is resident at boot just to keep this one server up. A system unit
   needs neither a login session nor linger.

## What this plan does *not* close

- **The remote agent still executes code by design.** The plan only narrows *which
  files* it can reach (decision point 2); within its reach it has a full shell.
- **Tailnet exposure is unchanged** — still tailnet-only + HTTP basic auth. A Tailscale
  ACL remains optional further hardening.
- **opencode's own vulnerability surface** (node, agent tools, MCP, plugins) — mitigated
  by keeping the package current via the flake.
- **The tailscale serve config stays manual** unless step 7 is implemented.

## Target architecture

- A **system** unit `opencode-web` in `multi-user.target`; no linger involved.
- A dedicated system user `opencode` (non-wheel, no password, nologin, own group),
  state under `/var/lib/opencode` via `StateDirectory` (layout decision in point 3).
- **System-level** sops — the pattern already used on `nasnix`
  ([../hosts/nasnix/sops.nix](../hosts/nasnix/sops.nix)) — for the *same*
  `opencode_svc_password` secret and value, rendered to
  `/run/secrets/rendered/opencode-web.env` with `owner = "opencode"`, mode `0400`.
- Declarative opencode config for the service user via a second home-manager user
  config that imports the opencode block split out of [llm.nix](llm.nix) (same models,
  provider, theme as today's server — the llama-swap endpoint on the tailnet).
- `tailscale serve` keeps proxying `127.0.0.1:4096`: **no client-side change** — same
  Tailscale URL, same password, existing pairings survive (see decision point 3).

## Decision points (resolve before starting)

1. **Do TUI and mobile share one session list?** Today both share one DB; after the move
   they will not (different users and state).
   - *Option A (default): accept the split.* TUI sessions are local to akijowski;
     mobile sessions live under the service user.
   - *Option B: add a wrapper* so the TUI can run as the service user
     (`sudo -u opencode opencode` with matching env) and share state with the remote
     server. More moving parts — revisit only if the split is actually missed.
2. **Which directories may the remote agent touch?**
   - *Strict:* the service user only touches its own state tree; `ProtectHome = true`
     means a remote session can see nothing under `/home/akijowski`.
   - *Scoped:* `ProtectHome = "read-only"` + `ReadPath`/`WritePath` for specific project
     dirs, with per-directory group/ACL write access granted deliberately.
   - If the phone is used to edit repos under `/home/akijowski`, scoped access is
     required for those paths.
3. **Secret handling.**
   - Keep the same `opencode_svc_password` value so device pairings survive (recommended;
     session tokens are signed by the server password). Rotating means re-pairing every
     device.
   - System sops key: reuse akijowski's age keyfile (nasnix pattern — root reads the
     file; no re-encryption) or mint a dedicated system age key and `sops add` its
     recipient to `secrets/secrets.yaml` (currently encrypted to exactly one recipient:
     akijowski's user key `age1w5tlx0jc…`). The dedicated key removes the age private
     key from a user home.

## Implementation steps

0. **Prereqs:** resolve the decision points.

1. **User + module.** New system-side file `modules/hosts/devnix/opencode-web.nix`
   (imports it from `modules/hosts/devnix/default.nix`, next to `configuration.nix`
   and `users.nix`):
   ```nix
   users.users.opencode = {
     isSystemUser = true;
     group = "opencode";
     description = "OpenCode web service";
   };
   users.groups.opencode = {};
   ```

2. **System sops** (same file). The host's `default.nix` gains
   `inputs.sops-nix.nixosModules.sops` (nasnix already does this); option names
   verified against the pinned fork:
   ```nix
   sops = {
     age.keyFile = "/home/akijowski/.config/sops/age/keys.txt"; # or dedicated key (decision 3)
     age.generateKey = false;
     defaultSopsFile = ../../secrets/secrets.yaml;
     secrets.opencode_svc_password = {
       owner = "opencode";
       mode  = "0400";
     };
     templates."opencode-web.env" = {
       owner   = "opencode";
       content = ''
         OPENCODE_SERVER_PASSWORD=${config.sops.placeholder.opencode_svc_password}
       '';
     };
   };
   ```
   Templates render to `/run/secrets/rendered/<name>` by default in this fork
   (`path` is overridable; `owner`/`mode` per template). Confirm the system sops unit
   name after enabling (user-side one is `sops-nix.service`) and that `sops.placeholder`
   is exposed in the system context before relying on it.

3. **Split the shared config.** Extract the `programs.opencode` block from
   [llm.nix](llm.nix) into its own module (e.g. `modules/home-manager/opencode.nix`) —
   as it stands, `llm.nix` also carries Herdr config, packages, and a fetched skill
   file that the service user doesn't need. Import the new module from both
   akijowski's config and the service user's config. Add a second home-manager user
   (wired like `home-manager.users.akijowski = ./akijowski.nix` in
   [../hosts/devnix/users.nix](../hosts/devnix/users.nix)):
   `home-manager.users.opencode` importing the opencode module only.

4. **Unit** (same file; starting point — test the sandbox with node/V8 before finalizing):
   ```nix
   systemd.services.opencode-web = {
     description = "OpenCode web service (tailnet-exposed via tailscale serve)";
     wantedBy = [ "multi-user.target" ];
     after = [ "network.target" "<sops-unit>" ];
     wants = [ "<sops-unit>" ];
     serviceConfig = {
       Type = "simple";
       User = "opencode";
       Group = "opencode";
       EnvironmentFile = "/run/secrets/rendered/opencode-web.env";
       StateDirectory = "opencode"; # /var/lib/opencode
       Environment = [
         "HOME=%S/opencode"
         "XDG_CONFIG_HOME=%S/opencode/.config"
         "XDG_STATE_HOME=%S/opencode"
         "XDG_CACHE_HOME=%S/opencode/.cache"
       ];
       ExecStart = "${pkgs.opencode}/bin/opencode serve --hostname 127.0.0.1 --port 4096";
       Restart = "always";
       RestartSec = 5;
       NoNewPrivileges = true;
       ProtectSystem = "strict";
       ProtectHome = true; # or "read-only" + ReadPath/WritePath (decision 2)
       PrivateTmp = true;
       PrivateDevices = true;
       ProtectKernelTunables = true;
       ProtectKernelModules = true;
       ProtectControlGroups = true;
       ProtectClock = true;
       ProtectHostname = true;
       RestrictAddressFamilies = [ "AF_UNIX" "AF_INET" "AF_INET6" ];
       RestrictNamespaces = true;
       RestrictRealtime = true;
       RestrictSUIDSGID = true;
       LockPersonality = true;
       RemoveIPC = true;
       CapabilityBoundingSet = [ ];
       # SystemCallFilter= and MemoryDenyWriteExecute: verify against node/V8 JIT first.
     };
   };
   ```
   If home-manager places the service user's config in a real home directory instead,
   drop the XDG overrides and use `ProtectHome = "read-only"` +
   `WritePath = "/home/opencode/.local"`. Note: a system and a user unit may share the
   name `opencode-web` without conflict, but give the new one a distinct name
   (e.g. `opencode-web-system`) until the old user unit is removed, so `systemctl`
   output stays unambiguous during cutover.

5. **Cutover** (short maintenance window; mobile unreachable for a few minutes):
   1. `sudo nixos-rebuild switch --flake .#devnix`
   2. Stop the old user unit: `systemctl --user disable --now opencode-web`
   3. Migrate session state (copy whatever of the three exists):
      ```sh
      install -d -o opencode -g opencode /var/lib/opencode/.local/share/opencode
      cp ~/.local/share/opencode/opencode.db{,-wal,-shm} /var/lib/opencode/.local/share/opencode/ 2>/dev/null
      chown opencode:opencode /var/lib/opencode/.local/share/opencode/opencode.db*
      ```
      (Also move `repos/`, `shell/`, `snapshot/` from the old state dir only if decision
      2 keeps them in the service user's scope.)
   4. `sudo systemctl start opencode-web-system` and verify the phone.
   5. If sessions are not visible on the phone, re-pair once with the recipe in
      [opencode-web.nix](opencode-web.nix) (`POST /api/pair` + `/auth/connect/<code>`).

6. **Remove the old pieces** once verified: drop `programs.opencode.web`, the sops
   template/secret, and `systemd.user.services.opencode-web` from
   [opencode-web.nix](opencode-web.nix). Keep the `service.json` disable and the pairing
   docs — or move both into the shared opencode module if standalone TUI becomes the
   norm for *all* hosts (including llm). Re-evaluate `users.users.akijowski.linger`:
   other user services still exist (11 enabled at last check) so linger itself stays;
   the user-level sops service also stays while akijowski still has
   `onepass_svc_acct_nixos`.

7. **(Optional) Declarative tailscale serve.** NixOS 27.05 ships
   `services.tailscale.serve.*` (`nixos/modules/services/networking/tailscale-serve.nix`
   in the pinned nixpkgs). Mirror the current manual config
   (`--service=svc:opencode --https=443 --bg 4096`) and drop the manual command.

8. **Docs:** update the pointer in [opencode-web.nix](opencode-web.nix), mark this file
   done, and record the new layout wherever host runbooks live.

## Verification checklist (post-cutover)

- `ss -ltnp` → only `127.0.0.1:4096`, owned by the new system unit.
- Auth: `GET /api/info` → 401 unauthenticated, 401 wrong password, 200 with the sops
  password.
- `ls -la /run/secrets/rendered/opencode-web.env` → owned by `opencode`, mode `0400`,
  not world-readable.
- `systemctl show opencode-web-system -p ProtectHome,ProtectSystem,NoNewPrivileges,CapabilityBoundingSet`.
- Phone: existing sessions visible and working (no re-pair expected — same secret value).
- TUI over SSH: `opencode` works standalone as akijowski; `opencode service status`
  still reports `stopped`; nothing on `49374`.
- `journalctl -u opencode-web-system` clean after a reboot.

## Rollback

- Until step 6, the old user-unit module still exists: `sudo nixos-rebuild switch
  --rollback` restores the pre-cutover generation and the old unit; the original DB at
  `~/.local/share/opencode/opencode.db` was only copied, never moved. Sessions created
  on the new state tree *during the trial* are lost unless copied back.
- After step 6: revert the commit, rebuild, and copy the DB back in reverse.
