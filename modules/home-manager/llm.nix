{
  pkgs,
  lib,
  config,
  ...
}: {
  # --- OpenCode --- #
  programs.opencode = {
    enable = true;
    cli = {
      theme = {
        name = "tokyonight";
        mode = "system";
      };
    };
    settings = {
      autoshare = false;
      autoupdate = true;
      default_agent = "plan";
      enabled_providers = ["llama.cpp"];
      provider = {
        "llama.cpp" = {
          npm = "@ai-sdk/openai-compatible";
          name = "llama-swap (local)";
          options = {
            # use the Tailscale service (see hosts/llm/ai.nix)
            baseURL = "https://llama-swap.tail1936d9.ts.net/v1";
          };
          models = {
            "qwen3.8:27B-q4" = {
              name = "Qwen3.8 27B (local)";
              limit = {
                context = 128000;
                output = 32768;
              };
            };
            "gemma-4:26B-q4" = {
              name = "Gemma4 26B (local)";
              limit = {
                context = 32768;
                output = 16384;
              };
            };
            "ornith-1:35B-q4" = {
              name = "Ornith v1 35B (local)";
              limit = {
                context = 32768;
                output = 16384;
              };
            };
          };
        };
      };
    };
  };
  # --- Herdr --- #
  programs.herdr = {
    enable = true;
    settings = {
      theme.name = "rose-pine";
      keys = {
        prefix = "ctrl+a";
        split_vertical = "prefix+%";
        split_horizontal = "prefix+shift+'";
      };
    };
  };

  # --- Herdr SSH Wrapper --- #
  # Wrapper script that preserves SSH_AUTH_SOCK from parent shell
  # See: https://github.com/herdrdev/herdr/issues/1931
  # Herdr's server daemon doesn't inherit SSH_AUTH_SOCK from parent shell,
  # so this wrapper preserves it by exec'ing herdr with the current environment
  home.packages = with pkgs; [
    (writeShellScriptBin "herdr-ssh" ''
      # Wrapper for herdr that preserves SSH_AUTH_SOCK from parent shell
      # See: https://github.com/herdrdev/herdr/issues/1931
      # This fixes SSH agent forwarding in herdr panes (issue: herdr server daemon
      # doesn't inherit SSH_AUTH_SOCK from parent shell)
      exec herdr "$@"
    '')
  ];

  # --- Herdr Agent Skill --- #
  home.file.".agents/skills/herdr/SKILL.md" =
    lib.mkIf
    (config.programs.opencode.enable && config.programs.herdr.enable)
    {
      source = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/herdrdev/herdr/v0.8.0/skills/herdr/SKILL.md";
        sha256 = "17xjkpxx1w9ari1pcczw1g1skl8l8sgdg0lxw042gygb08pii1h7";
      };
    };
}
