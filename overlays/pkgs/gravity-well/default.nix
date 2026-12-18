{ lib
, stdenvNoCC
, fetchFromGitHub
, makeWrapper
, makeDesktopItem
, copyDesktopItems
, electron
, nodejs_22 }:

# Gravity Well: Gemini (Robin gRPC) client + T3 Code ACP provider.
# The app has no runtime npm deps (electron/electron-builder are dev-only),
# so we just ship the sources and run them with nixpkgs' electron / node.
stdenvNoCC.mkDerivation rec {
  pname = "gravity-well";
  version = "2.0.2";

  src = fetchFromGitHub {
    owner = "LiamRay11";
    repo = "Gravity-Well";
    rev = "2371a8099c314ed56b4b4d2209641ab14d2006f3";
    hash = "sha256-h3vMbKU5Bkb+foGxy03qDpcCM/4P7nEDdaOT/+2Ho1Q=";
  };

  sourceRoot = "${src.name}/gemini-local-mcp";

  nativeBuildInputs = [ makeWrapper copyDesktopItems ];

  installPhase = ''
    runHook preInstall

    app=$out/share/gravity-well
    mkdir -p $app $out/bin
    cp -r main.js preload.js acp-main.js config.js package.json lib servers template ui build $app/

    install -Dm644 build/icon.png $out/share/icons/hicolor/512x512/apps/gravity-well.png

    # GUI
    makeWrapper ${lib.getExe electron} $out/bin/gravity-well \
      --add-flags $app

    # ACP stdio provider for T3 Code (node >= 22 for node:sqlite)
    makeWrapper ${lib.getExe nodejs_22} $out/bin/gravity-well-acp \
      --add-flags $app/acp-main.js

    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "gravity-well";
      desktopName = "Gravity Well";
      exec = "gravity-well";
      icon = "gravity-well";
      categories = [ "Development" ];
    })
  ];

  meta = {
    description = "Gemini Robin client and T3 Code ACP provider with local MCP tools";
    homepage = "https://github.com/LiamRay11/Gravity-Well";
    license = lib.licenses.gpl3Only;
    mainProgram = "gravity-well";
    platforms = lib.platforms.linux;
  };
}
