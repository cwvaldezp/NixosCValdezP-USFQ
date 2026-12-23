{ config, lib, pkgs, ... }:

# ============================================================
# LENOVO THINKPAD T16 GEN 4 — EC11G2322
# Intel Core Ultra 7 255U, gráficos Intel, 32 GB RAM
# Wi-Fi Intel AX211, Ethernet Intel I219-V
# Disco: Windows (C:) + NixOS en espacio propio:
#   nvme0n1p5  ESP de NixOS (1 GB, FAT32)  -> /boot
#   nvme0n1p6  LUKS2 -> btrfs (@root, @home, @nix)
# La ESP de Windows (100 MB) NO se usa: es muy pequeña.
# ============================================================

{
  imports = [
    # Se genera durante la instalación con nixos-generate-config.
    # Contiene los UUID del disco y el dispositivo LUKS.
    ./hardware-configuration.nix

    
    # Impresora Epson L4160
    ../../modules/printers.nix

    # Firma electronica Ecuador
    ../../modules/firmaec.nix

    # Proteccion de concurrencia Chromium y PWA
    ../../modules/chromium.nix


    ../../modules/windows-mount.nix
  ];

  networking.hostName = "EC11G2322";

  # ============================================================
  # DESBLOQUEO AUTOMATICO LUKS2 MEDIANTE TPM 2.0
  # ============================================================
  # El initrd utiliza systemd para gestionar el desbloqueo.
  # TPM sin vinculacion a PCR: prioriza comodidad.
  # La contrasena LUKS2 se conserva como recuperacion.
  boot.initrd.systemd.enable = true;

  boot.initrd.luks.devices."cryptroot".crypttabExtraOpts = [
    "tpm2-device=auto"
  ];

  # ============================================================
  # BTRFS (mismas opciones que EC11G1052)
  # ============================================================
  fileSystems."/".options = [
    "compress=zstd"
  ];

  fileSystems."/home".options = [
    "compress=zstd"
  ];

  fileSystems."/nix".options = [
    "compress=zstd"
    "noatime"
  ];

  # ============================================================
  # DUAL BOOT WINDOWS
  # Windows guarda la hora en hora local; así no se desfasa
  # al cambiar de sistema.
  # Para arrancar Windows: F12 al encender (menú de Lenovo).
  # Opcional — Windows en el menú de systemd-boot (ver INSTALAR-T16.md):
  # ============================================================
  time.hardwareClockInLocalTime = true;

  boot.loader.systemd-boot.edk2-uefi-shell.enable = true;
  boot.loader.systemd-boot.windows."11" = {
    title = "Windows 11";
    efiDeviceHandle = "HD0b";
  };

  # ============================================================
  # HARDWARE INTEL / LENOVO
  # ============================================================
  # Gestión térmica de Intel
  services.thermald.enable = true;

  # Actualizaciones de firmware Lenovo (BIOS, Thunderbolt, etc.)
  services.fwupd.enable = true;

  # Gráficos Intel integrados (Arc / Xe): driver modesetting por defecto.
  # Sin NVIDIA en este equipo.

  # ============================================================
  # VERSION INICIAL DEL SISTEMA
  # NO cambiar después de instalar.
  # Debe coincidir con el valor que genere nixos-generate-config.
  # ============================================================
  system.stateVersion = "26.05";
}
