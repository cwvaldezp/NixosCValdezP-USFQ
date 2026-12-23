{ pkgs, ... }:

let
  # ------------------------------------------------------------------
  # samloader-rs 2.2.0 construido desde fuente
  #
  # El canal del sistema (nixos-26.05) provee samloader-rs 1.1.0, que SOLO
  # descarga firmware. La 2.2.0 aporta flash, verify-md5, print-pit y las
  # correcciones de transporte USB necesarias para el SM-A015M.
  # Ningun nixpkgs distinto al del sistema: se usa pkgs.rustPlatform del canal.
  #
  # Tag 2.2.0 = commit 4dfea027767f3268e70dc130f169d459bd153cbf (2026-09-25)
  # Licencia: Apache-2.0
  # ------------------------------------------------------------------
  samloaderSrc = pkgs.fetchFromGitHub {
    owner = "topjohnwu";
    repo = "samloader-rs";
    tag = "2.2.0";
    hash = "sha256-KexuDojik7AmWzGErKwVoWk97ex0MtXcMoFOpFjg81Q=";
  };

  # Cargo.lock pineado por URL+hash: 245 paquetes, 0 dependencias git,
  # asi que no hacen falta outputHashes ni import-from-derivation.
  samloaderLock = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/topjohnwu/samloader-rs/2.2.0/Cargo.lock";
    hash = "sha256-lnrwxR9k4B5vu+AAFLiPC0UxP5dMnOi5QumQznORF0M=";
  };

  samloader-rs_2_2_0 = pkgs.rustPlatform.buildRustPackage {
    pname = "samloader-rs";
    version = "2.2.0";
    src = samloaderSrc;

    cargoLock.lockFile = samloaderLock;
    postPatch = ''
      cp ${samloaderLock} Cargo.lock
    '';

    nativeBuildInputs = [ pkgs.perl ];
    checkFeatures = [ "mock" ];

    # 4 tests de samloader-fus construyen un reqwest::blocking::Client y el
    # sandbox de Nix no expone certificados CA. Se aportan en vez de
    # desactivar los tests, para que los de odin/ y pit/ sigan corriendo.
    nativeCheckInputs = [ pkgs.cacert ];
    preCheck = ''
      export SSL_CERT_FILE=${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
      export NIX_SSL_CERT_FILE=$SSL_CERT_FILE
    '';

    meta = {
      description = "Download and flash firmware for Samsung devices";
      homepage = "https://github.com/topjohnwu/samloader-rs";
      license = pkgs.lib.licenses.asl20;
      mainProgram = "samloader";
    };
  };
  
  # ------------------------------------------------------------------
  # Insomnia 13.0.0 desde nixpkgs fijado
  #
  # El canal NixOS 26.05 del sistema proporciona Insomnia 12.2.0.
  # Se fija una revisión independiente de nixpkgs únicamente para
  # Insomnia, sin mover el resto del sistema a nixpkgs-unstable.
  # ------------------------------------------------------------------
  insomniaNixpkgsSrc = pkgs.fetchFromGitHub {
    owner = "NixOS";
    repo = "nixpkgs";
    rev = "c9fe7d12cd78d1adcd12dd15e24432dde5b155a0";
    hash = "sha256-5AIVFLRcx8YAwbFTVPTs7YhwJH7JyHfAQsvXmpovcXI=";
  };

  insomniaPkgs = import insomniaNixpkgsSrc {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
  };
   
in
{
  environment.systemPackages = with pkgs; [
    # Terminal y administración
    vim
    git
    git-lfs
    delta
    lazygit
    gh
    wget
    curl

    # Terminal moderno
    zsh
    starship
    zoxide
    fzf
    bat
    eza

    # Hardware / diagnóstico
    pciutils
    usbutils
    lm_sensors
    smartmontools
    nvme-cli

    # Utilidades
    btop
    tree
    jq
    ripgrep
    fd
    unzip
    p7zip
    fastfetch
    solaar

    # Desarrollo
    vscode
    powershell
    go
    python3
    uv
    insomniaPkgs.insomnia
    opencode
    antigravity-fhs
    
    # .NET - SDKs combinados para desarrollo
    (dotnetCorePackages.combinePackages [
      dotnetCorePackages.sdk_8_0-bin
      dotnetCorePackages.sdk_10_0-bin
    ])
    
    # Aplicaciones KDE
    kdePackages.kcalc
    appimage-run

    # Ofimática
    libreoffice-qt
    pdfarranger  # Editor gráfico de páginas PDF
    qpdf         # Manipulación de PDF desde terminal

    # Bases de Datos
    dbeaver-bin

    # Gestor de contraseñas
    keepassxc
    
    # Autenticación Kerberos
    krb5
    openldap

    # Herramientas de red / SMB
    samba
    dnsutils  # nslookup, dig y host

    # Navegadores
    chromium
    google-chrome    

    # Acceso remoto
    remmina

    # VPN - Palo Alto GlobalProtect
    gpclient
    gpauth
    libnotify

    # Inteligencia artificial
    claude-code

    # Fuentes
    nerd-fonts.jetbrains-mono

    # Android / ADB
    android-tools
    samloader-rs_2_2_0   # firmware Samsung: download / verify-md5 / print-pit / flash
  ];
}
