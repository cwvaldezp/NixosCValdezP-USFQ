{ config, lib, pkgs, ... }:

# ============================================================
# DELL EC11G1052
# Raptor Lake-P + NVIDIA RTX A1000, btrfs (sin cifrar)
# Dual boot con Windows en la misma ESP (600 MB).
# ============================================================

{
  imports = [
    ./hardware-configuration.nix
    ./monitoring.nix
  ];

  networking.hostName = "EC11G1052";

  # ============================================================
  # BTRFS
  # ============================================================
  fileSystems."/".options = [
    "subvol=@root"
    "compress=zstd"
  ];

  fileSystems."/home".options = [
    "subvol=@home"
    "compress=zstd"
  ];

  fileSystems."/nix".options = [
    "subvol=@nix"
    "compress=zstd"
    "noatime"
  ];

  # ============================================================
  # GRAFICOS - INTEL + NVIDIA RTX A1000
  # Intel: GPU principal
  # NVIDIA: PRIME Render Offload
  # ============================================================
  services.xserver.videoDrivers = [
    "modesetting"
    "nvidia"
  ];

  hardware.nvidia = {
    modesetting.enable = true;

    # RTX A1000 (Ampere) soporta el modulo abierto de NVIDIA.
    open = true;

    nvidiaSettings = true;

    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;

      intelBusId = "PCI:0@0:2:0";
      nvidiaBusId = "PCI:1@0:0:0";
    };
  };

  # ============================================================
  # VERSION INICIAL DEL SISTEMA
  # NO cambiar después de instalar.
  # ============================================================
  system.stateVersion = "26.05";
}
