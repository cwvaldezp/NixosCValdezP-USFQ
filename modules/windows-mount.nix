{ pkgs, ... }:

let
  windowsDevice =
    "/dev/disk/by-uuid/7c5d4027-02b8-456c-8a01-948279dfbc90";

  mapperName = "windows-bitlocker";
  mapperDevice = "/dev/mapper/${mapperName}";
  mountPoint = "/mnt/windows";
in
{
  systemd.services.windows-bitlocker-mount = {
    description = "Windows BitLocker - acceso solo lectura";

    wantedBy = [ "multi-user.target" ];

    after = [ "local-fs.target" ];

    path = [
      pkgs.cryptsetup
      pkgs.util-linux
      pkgs.coreutils
    ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      TimeoutStartSec = "30s";
    };

    script = ''
      set -eu

      echo "=== WINDOWS BITLOCKER ==="

      mkdir -p "${mountPoint}"

      if mountpoint -q "${mountPoint}"; then
        echo "Windows ya esta montado"
        exit 0
      fi

      if [ ! -b "${mapperDevice}" ]; then
        echo "Desbloqueando BitLocker..."

        cryptsetup open \
          --type bitlk \
          --readonly \
          --batch-mode \
          "${windowsDevice}" \
          "${mapperName}"
      fi

      echo "Montando Windows en solo lectura..."

      mount -t ntfs3 \
        -o ro \
        "${mapperDevice}" \
        "${mountPoint}"

      echo "Windows montado correctamente"
    '';
  };
}
