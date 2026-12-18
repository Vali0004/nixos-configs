{ lib
, stdenvNoCC
, makeWrapper
, python3
, gravity-well }:

# Stdlib-only Python bridge + SQLite queue providing the t3_* worker tools
# that Gravity Well's hypervisor uses. Same source tree as gravity-well.
stdenvNoCC.mkDerivation {
  pname = "gemini-task-bridge";
  inherit (gravity-well) version src;

  sourceRoot = "${gravity-well.src.name}/gemini-task-bridge";

  nativeBuildInputs = [ makeWrapper ];

  installPhase = ''
    runHook preInstall

    app=$out/share/gemini-task-bridge
    mkdir -p $app $out/bin
    cp -r *.py gemini-worker-skill $app/

    # Share the queue with gravity-well (lib/bridge.js defaults to this path).
    # The upstream config.json holds a Windows path, so it isn't shipped.
    makeWrapper ${lib.getExe python3} $out/bin/gemini-task-bridge \
      --add-flags "-u $app/cli.py" \
      --run 'export GEMINI_TASK_BRIDGE_DB="''${GEMINI_TASK_BRIDGE_DB:-$HOME/.t3/tools/gemini-task-bridge/state.db}"' \
      --run 'mkdir -p "$(dirname "$GEMINI_TASK_BRIDGE_DB")"'

    runHook postInstall
  '';

  meta = gravity-well.meta // {
    description = "SQLite task queue bridge providing t3_* worker tools for Gravity Well";
    mainProgram = "gemini-task-bridge";
  };
}
