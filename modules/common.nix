{ config, lib, pkgs, ... }:

# ============================================================
# CONFIGURACIÓN COMÚN A TODOS LOS EQUIPOS
# Todo lo que no depende del hardware.
# Lo específico de cada máquina va en hosts/<nombre>/default.nix
# ============================================================

{
  imports = [
    ./packages.nix
    ./shell.nix
    ./vpn-usfq.nix
    ./kerberos.nix
    ./keepass-backup.nix
    ./containers.nix
  ];

  # ============================================================
  # ARRANQUE UEFI
  # ============================================================
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  # ============================================================
  # RED
  # ============================================================
  networking.networkmanager.enable = true;

  # ============================================================
  # BLUETOOTH
  # ============================================================
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  # LOGITECH WIRELESS
  # Habilita soporte y reglas udev para dispositivos Logitech
  # Unifying/Bolt. Usado actualmente por el mouse M720 Triathlon.
  hardware.logitech.wireless.enable = true;

  # ============================================================
  # THUNDERBOLT / USB4
  # Docks Thunderbolt (ambos equipos tienen Thunderbolt 4)
  # ============================================================
  services.hardware.bolt.enable = true;

  # ============================================================
  # LOCALIZACION
  # ============================================================
  time.timeZone = "America/Guayaquil";

  i18n.defaultLocale = "es_EC.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "es_EC.UTF-8";
    LC_IDENTIFICATION = "es_EC.UTF-8";
    LC_MEASUREMENT = "es_EC.UTF-8";
    LC_MONETARY = "es_EC.UTF-8";
    LC_NAME = "es_EC.UTF-8";
    LC_NUMERIC = "es_EC.UTF-8";
    LC_PAPER = "es_EC.UTF-8";
    LC_TELEPHONE = "es_EC.UTF-8";
    LC_TIME = "es_EC.UTF-8";
  };

  # ============================================================
  # ENTORNO GRAFICO - KDE PLASMA 6
  # ============================================================
  services.xserver.enable = true;

  services.displayManager.sddm.enable = true;
  services.displayManager.sddm.wayland.enable = true;

  services.desktopManager.plasma6.enable = true;

  # Workaround para crash conocido de kscreenlocker_greet (segfault en
  # el JIT de QML, "memfd:sljit") en Plasma 6 / Qt 6.12. Al forzar el
  # interprete en vez del JIT, kscreenlocker_greet deja de morir y
  # reiniciarse, que es lo que hacia parecer que la lock screen no
  # respondia al escribir la contrasena y presionar Enter.
  environment.sessionVariables.QV4_FORCE_INTERPRETER = "1";

  services.xserver.xkb = {
    layout = "latam";
    variant = "";
  };

  # Touchpad
  services.libinput.enable = true;

  # ============================================================
  # AUDIO
  # ============================================================
  security.rtkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ============================================================
  # USUARIO
  # ============================================================
  users.users.cvaldezp = {
    isNormalUser = true;
    description = "Carlos Valdez";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  # ============================================================
  # MEMORIA
  # No utilizaremos particion swap.
  # ============================================================
  zramSwap.enable = true;

  # ============================================================
  # SOFTWARE BASE
  # ============================================================
  programs.firefox.enable = true;

  # ============================================================
  # SSH Agent
  programs.ssh.startAgent = true;
  # ============================================================

  # ============================================================
  # NIX
  # ============================================================
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Limpieza automática de generaciones viejas y deduplicación del store.
  # (Nuevo: EC11G1052 no lo tenía.)
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  nix.settings.auto-optimise-store = true;

  # ============================================================
  # COMPATIBILIDAD CON BINARIOS LINUX EXTERNOS
  # Claude Code VS Code y otras herramientas no empaquetadas
  # ============================================================
  programs.nix-ld.enable = true;


  nixpkgs.config.allowUnfree = true;

  # ============================================================
  # SEGURIDAD
  # ============================================================
  networking.firewall.enable = true;

  # ============================================================
  # GRAFICOS - INTEL (base común)
  # VA-API: decodificación de video por hardware en Chromium/Teams.
  # ============================================================
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
    ];
  };
}
