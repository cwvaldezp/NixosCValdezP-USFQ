{ pkgs, ... }:

{
  systemd.user.services.keepass-backup = {
    description = "Respaldo versionado de la base KeePassXC";

    serviceConfig = {
      Type = "oneshot";
      UMask = "0077";
    };

    path = with pkgs; [
      coreutils
      findutils
    ];

    script = ''
      set -eu

      SOURCE="$HOME/Documentos/Personales/KeePass/TrabajoUSFQ.kdbx"
      BACKUP_DIR="$HOME/Documentos/Personales/KeePass/respaldos"

      if [ ! -f "$SOURCE" ]; then
        echo "ERROR: no existe la base KeePassXC: $SOURCE" >&2
        exit 1
      fi

      mkdir -p "$BACKUP_DIR"
      chmod 700 "$BACKUP_DIR"

      TIMESTAMP="$(${pkgs.coreutils}/bin/date '+%Y%m%d-%H%M%S')"
      DEST="$BACKUP_DIR/TrabajoUSFQ-$TIMESTAMP.kdbx"

      ${pkgs.coreutils}/bin/cp --preserve=mode "$SOURCE" "$DEST"
      ${pkgs.coreutils}/bin/chmod 600 "$DEST"

      echo "Respaldo creado: $DEST"

      # Conservar solamente los 30 respaldos automáticos más recientes.
      # TrabajoUSFQ.old.kdbx no coincide con este patrón y nunca se elimina.
      ${pkgs.coreutils}/bin/ls -1t "$BACKUP_DIR"/TrabajoUSFQ-[0-9]*.kdbx 2>/dev/null \
        | ${pkgs.coreutils}/bin/tail -n +31 \
        | ${pkgs.findutils}/bin/xargs -r ${pkgs.coreutils}/bin/rm --
    '';
  };

  systemd.user.timers.keepass-backup = {
    description = "Respaldo diario de KeePassXC";

    wantedBy = [ "timers.target" ];

    timerConfig = {
      OnCalendar = "daily";
      Persistent = true;
      RandomizedDelaySec = "5m";
      Unit = "keepass-backup.service";
    };
  };
}
