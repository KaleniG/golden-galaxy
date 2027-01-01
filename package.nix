{ lib
, stdenv
, makeWrapper
, makeDesktopItem
, copyDesktopItems
, winePackages
  # Not called "wine", or callPackage would fill in the stable 11.0.
, winePackage ? (if lib.versionAtLeast winePackages.stable.version "11.21" then winePackages.stable else winePackages.unstable)
, coreutils
, findutils
, gnugrep
, gnused
, libx11
, libxrandr
, libnotify
, p7zip
, util-linux
, xdotool
, xwayland
, zenity
  # Where the game is kept, e.g. "$HOME/Games/GoldenGalaxy".
  # null: ~/.local/share/golden-galaxy
, gameFolder ? null
}:

let
  wrapperArgs = [
    "--set" "GOLDENGALAXY_PACKAGED" "1"
    "--prefix" "PATH" ":" (lib.makeBinPath [
      winePackage coreutils findutils gnugrep gnused libnotify p7zip util-linux xdotool xwayland zenity
    ])
  ] ++ lib.optionals (gameFolder != null) [
    # Double quotes, so that $HOME in it works.
    "--run" ''export GOLDENGALAXY_DIR="''${GOLDENGALAXY_DIR:-${gameFolder}}"''
  ];
in
stdenv.mkDerivation {
  pname = "golden-galaxy";
  version = "1.0.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./golden-galaxy ./icon.png ./frame.c ./cover.c ];
  };

  nativeBuildInputs = [ makeWrapper copyDesktopItems ];
  buildInputs = [ libx11 libxrandr ];
  dontConfigure = true;
  buildPhase = ''
    runHook preBuild
    $CC -O2 -Wall -Wextra -shared -fPIC -o frame.so frame.c -ldl
    $CC -O2 -Wall -Wextra -o cover cover.c -lX11 -lXrandr
    runHook postBuild
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "golden-galaxy";
      desktopName = "Golden Galaxy";
      comment = "Shoot your way through space in a golden rocket";
      exec = "golden-galaxy choose";
      icon = "golden-galaxy";
      categories = [ "Game" ];
      startupWMClass = "stdrt.exe";
      actions.full = { name = "Play in Full Screen"; exec = "golden-galaxy play"; };
      actions.window = { name = "Play in a Small Window"; exec = "golden-galaxy window"; };
    })
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 golden-galaxy $out/bin/golden-galaxy
    install -Dm644 icon.png $out/share/icons/hicolor/256x256/apps/golden-galaxy.png
    install -Dm755 frame.so $out/libexec/golden-galaxy/frame.so
    install -Dm755 cover $out/libexec/golden-galaxy/cover
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/golden-galaxy ${lib.escapeShellArgs wrapperArgs} --set GOLDENGALAXY_FRAME $out/libexec/golden-galaxy/frame.so --set GOLDENGALAXY_COVER $out/libexec/golden-galaxy/cover
  '';

  meta = {
    description = "Setup and launcher for Golden Galaxy (2013) with Wine; the game itself is not included";
    homepage = "https://github.com/KaleniG/golden-galaxy";
    license = lib.licenses.mit;
    mainProgram = "golden-galaxy";
    platforms = [ "x86_64-linux" ];
  };
}
