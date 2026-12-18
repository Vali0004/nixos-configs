{ config
, lib
, options
, pkgs
, ... }:

let
  cfg = config.programs.gravity-well;
  bridge = lib.getExe pkgs.gemini-task-bridge;
  acp = "${pkgs.gravity-well}/bin/gravity-well-acp";
  jq = lib.getExe pkgs.jq;
in {
  options.programs.gravity-well = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Whether to enable Gravity Well (Gemini client + T3 Code ACP provider).";
    };

    t3code.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to install T3 Code alongside Gravity Well.";
    };

    user = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = ''
        Home-manager user whose configs get the bridge MCP server and the
        T3 Code provider merged in (existing entries are preserved).
      '';
    };
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      environment.systemPackages = [
        pkgs.gravity-well
        pkgs.gemini-task-bridge
      ] ++ lib.optionals cfg.t3code.enable [
        pkgs.t3code
        pkgs.t3code-desktop
      ];
    }

    # Merge instead of home.file so other tools (Gemini CLI, T3 Code itself)
    # can keep writing to these files.
    # Only hosts that import home-manager have the option, mkIf alone still needs it to exist
    (lib.optionalAttrs (options ? home-manager) (lib.mkIf (cfg.user != null) {
      home-manager.users.${cfg.user} = { lib, ... }: {
        home.activation.gravityWell = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          merge() {
            file="$1"; filter="$2"
            run mkdir -p "$(dirname "$file")"
            [ -s "$file" ] || echo '{}' > "$file"
            tmp="$(mktemp)"
            if ${jq} "$filter" "$file" > "$tmp"; then
              run mv "$tmp" "$file"
            else
              rm -f "$tmp"; echo "gravity-well: could not merge into $file" >&2
            fi
          }

          # Read by gravity-well (lib/tools.js) to expose the t3_* worker tools
          merge "$HOME/.gemini/config/mcp_config.json" \
            '.mcpServers["gemini-task-bridge"] = { command: "${bridge}", args: ["worker-mcp"] }'

          ${lib.optionalString cfg.t3code.enable ''
            merge "$HOME/.t3/userdata/settings.json" \
              '.providerInstances["gravity-well"] = {
                 driver: "acpRegistry",
                 displayName: "Gravity Well",
                 enabled: true,
                 config: { source: "local", commandPath: "${acp}", commandArgs: [] }
               }'
          ''}
        '';
      };
    }))
  ]);
}
