{ lib
, fetchurl
, appimageTools
}:

let
  pname = "greport";
  version = "2.24.326";

  # The vendor publishes only an unversioned "latest" URL, so a new upload
  # breaks this hash. Bump `version` from the X-AppImage-Version in the new
  # build's .desktop and refresh the hash with:
  #   nix store prefetch-file --name gReport.AppImage <url>
  src = fetchurl {
    url = "https://storage.lootus.cloud/greport/linux-x64/gReport.App-linux-x64.AppImage";
    hash = "sha256-nXXHykcSQmtq9Ay3FVCFBdHUidFCs5aYaTmi3UxX0RM=";
    name = "${pname}-${version}.AppImage";
  };

  appimageContents = appimageTools.extractType2 {
    inherit pname version src;
  };

in
appimageTools.wrapType2 {
  inherit pname version src;

  # Self-contained .NET app with a Photino (WebKitGTK) UI. Photino.Native.so
  # links webkit2gtk-4.1 + libnotify directly; the .NET runtime dlopen()s ICU
  # and OpenSSL, so they must be in the FHS env too or it dies at startup.
  # The bundled Velopack self-updater can't write into the store; updates come
  # through this file instead.
  extraPkgs = pkgs: with pkgs; [
    webkitgtk_4_1
    libnotify
    icu
    openssl
  ];

  extraInstallCommands = ''
    install -Dm444 ${appimageContents}/gReport.App.desktop $out/share/applications/greport.desktop
    install -Dm444 ${appimageContents}/gReport.App.png \
      $out/share/icons/hicolor/128x128/apps/gReport.App.png
    substituteInPlace $out/share/applications/greport.desktop \
      --replace-fail 'Exec=gReport.App' 'Exec=greport'
  '';

  meta = with lib; {
    description = "gReport (Lootus)";
    homepage = "https://storage.lootus.cloud/greport/";
    license = licenses.unfree;
    sourceProvenance = with sourceTypes; [ binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "greport";
  };
}
