{ pkgs }:

let
  lib = pkgs.lib;

  runtimeLibs = with pkgs; [
    libx11
    libxext
    libxrender
    libxtst
    libxi
    freetype
    fontconfig
    alsa-lib
    zlib
    stdenv.cc.cc.lib
  ];

  libraryPath = lib.makeLibraryPath runtimeLibs;

in
pkgs.stdenvNoCC.mkDerivation {
  pname = "firmaec";
  version = "5.3.0-2";

  src = ./firmaec_amd64.deb;

  nativeBuildInputs = with pkgs; [
    dpkg
    makeWrapper
  ];

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontPatchELF = true;

  installPhase = ''
    runHook preInstall

    echo "Validando integridad del instalador"

    echo "f89150c8c88c8eedaef62fb57d5f6e74e7d95dc8fff4936edaf2cea9907d6195  $src" \
      | sha256sum -c -

    mkdir -p extracted

    dpkg-deb -x "$src" extracted

    mkdir -p "$out/share/firmaec"
    mkdir -p "$out/share/applications"
    mkdir -p "$out/bin"

    cp -a extracted/usr/share/firmaec/. \
      "$out/share/firmaec/"

    # Eliminar lanzadores originales con rutas /usr/share.
    rm "$out/share/firmaec/firmador"
    rm "$out/share/firmaec/firmaec"

    # FirmaEC StandAlone.
    makeWrapper \
      "$out/share/firmaec/jre/bin/java" \
      "$out/bin/firmador" \
      --prefix LD_LIBRARY_PATH : \
      "$out/share/firmaec/jre/lib:$out/share/firmaec/jre/lib/server:${libraryPath}" \
      --add-flags "-jar $out/share/firmaec/firmador-jar-with-dependencies.jar"

    # FirmaEC Transversal.
    makeWrapper \
      "$out/share/firmaec/jre/bin/java" \
      "$out/bin/firmaec" \
      --prefix LD_LIBRARY_PATH : \
      "$out/share/firmaec/jre/lib:$out/share/firmaec/jre/lib/server:${libraryPath}" \
      --add-flags "-jar $out/share/firmaec/cliente-jar-with-dependencies.jar"

    # Lanzador gráfico principal.
    cat > "$out/share/applications/firmador.desktop" <<DESKTOP
    [Desktop Entry]
    Type=Application
    Name=FirmaEC
    Comment=Firma electronica de documentos
    Exec=$out/bin/firmador %u
    Icon=$out/share/firmaec/firmadigital.ico
    Terminal=false
    StartupNotify=false
    Categories=Office;Utility;
    DESKTOP

    # Integración con aplicaciones web.
    cat > "$out/share/applications/firmaec.desktop" <<DESKTOP
    [Desktop Entry]
    Type=Application
    Name=FirmaEC Transversal
    Comment=FirmaEC para sistemas transversales
    Exec=$out/bin/firmaec %u
    Icon=$out/share/firmaec/firmadigital.ico
    MimeType=x-scheme-handler/firmaec;
    Terminal=false
    NoDisplay=true
    StartupNotify=false
    DESKTOP

    runHook postInstall
  '';

  meta = {
    description = "Firma electronica de documentos del Ecuador";
    homepage = "https://www.firmadigital.gob.ec/";
    platforms = [ "x86_64-linux" ];
    mainProgram = "firmador";
  };
}
