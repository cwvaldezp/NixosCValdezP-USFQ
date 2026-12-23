{ pkgs, lib, ... }:

let
  chromiumSafe = pkgs.writeShellScriptBin "chromium-safe" ''
    # Chromium Safe Launcher v1.0.1

    set -euo pipefail
    umask 077

    export PATH=${lib.makeBinPath [
      pkgs.coreutils
      pkgs.util-linux
      pkgs.procps
      pkgs.iproute2
      pkgs.gnugrep
      pkgs.gawk
    ]}:$PATH

    BROWSER="${pkgs.chromium}/bin/chromium"
    PROFILE="$HOME/.config/chromium"
    RUNTIME="''${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR no disponible}"
    LOCKFILE="$RUNTIME/chromium-safe.lock"

    log() {
        logger -t chromium-safe -- "$*" || true
        printf '[chromium-safe] %s\n' "$*" >&2
    }

    fail() {
        log "ERROR: $*"
        exit 1
    }

    main_processes() {
        ps -u "$(id -u)" -ww -o pid=,stat=,comm=,args= |
            awk '
                $3 == "chromium" &&
                $2 !~ /^[ZX]/ &&
                $0 !~ /--type=/ {
                    print
                }
            '
    }

    main_count() {
        main_processes |
            awk 'NF { n++ } END { print n+0 }'
    }

    profile_ready() {
        local owner pid socket comm sockets

        owner=$(readlink "$PROFILE/SingletonLock") ||
            return 1

        pid="''${owner##*-}"

        [[ "$pid" =~ ^[0-9]+$ ]] ||
            return 1

        [[ "$owner" == "$(hostname)-$pid" ]] ||
            return 1

        comm=$(ps -p "$pid" -o comm=) ||
            return 1

        [[ "$comm" == "chromium" ]] ||
            return 1

        [[ -O "/proc/$pid" ]] ||
            return 1

        socket=$(readlink "$PROFILE/SingletonSocket") ||
            return 1

        [[ -S "$socket" ]] ||
            return 1

        sockets=$(ss -xlp) ||
            return 1

        printf '%s\n' "$sockets" |
            awk -v path="$socket" -v pid="$pid" '
                $2 == "LISTEN" {
                    for (i=1; i<=NF; i++) {
                        if ($i == path &&
                            index($0, "pid=" pid ","))
                            found=1
                    }
                }
                END { exit !found }
            '
    }

    # Esperar tres comprobaciones consecutivas correctas.
    # El propietario y el socket deben permanecer iguales.
    wait_stable_profile() {
        local expected_owner="$1"
        local expected_socket="$2"
        local stable=0
        local i current_owner current_socket

        for ((i=0; i<20; i++)); do

            current_owner=$(readlink "$PROFILE/SingletonLock") ||
                return 1

            current_socket=$(readlink "$PROFILE/SingletonSocket") ||
                return 1

            [[ "$current_owner" == "$expected_owner" ]] ||
                return 1

            [[ "$current_socket" == "$expected_socket" ]] ||
                return 1

            if profile_ready && [[ "$(main_count)" -eq 1 ]]; then

                stable=$((stable + 1))

                if [[ "$stable" -ge 3 ]]; then
                    log "Perfil estabilizado: $expected_owner"
                    return 0
                fi

            else
                stable=0
            fi

            sleep 0.5
        done

        log "Procesos detectados al agotar la espera:"
        main_processes >&2 || true

        return 1
    }

    # Este lanzador protege exclusivamente el perfil habitual.
    for arg in "$@"; do
        case "$arg" in
            --user-data-dir|--user-data-dir=*)
                fail "No se permite cambiar el perfil protegido"
                ;;
        esac
    done

    [[ -d "$PROFILE" ]] ||
        fail "No existe el perfil Chromium"

    [[ -d "$RUNTIME" && -O "$RUNTIME" ]] ||
        fail "Directorio runtime inesperado"

    # Bloqueo independiente de Chromium.
    exec 9>"$LOCKFILE"

    flock -x -w 90 9 ||
        fail "Tiempo de espera del bloqueo agotado"

    log "Bloqueo de inicializacion adquirido"

    COUNT=$(main_count)

    if [[ "$COUNT" -gt 1 ]]; then
        fail "Multiples procesos principales detectados"
    fi

    # Esperar si existe un Chromium que aun se inicializa.
    if [[ "$COUNT" -eq 1 ]]; then

        for ((i=0; i<60; i++)); do
            if profile_ready; then
                break
            fi
            sleep 0.5
        done

        profile_ready ||
            fail "Chromium activo pero socket no disponible"

        OWNER=$(readlink "$PROFILE/SingletonLock")
        SOCKET=$(readlink "$PROFILE/SingletonSocket")

        log "Reutilizando propietario $OWNER"

        # El proceso hijo no debe heredar el bloqueo.
        "$BROWSER" --user-data-dir="$PROFILE" "$@" 9>&- &

        CHILD=$!

        for ((i=0; i<60; i++)); do
            if ! kill -0 "$CHILD" 2>/dev/null; then
                if wait "$CHILD"; then
                    wait_stable_profile "$OWNER" "$SOCKET" ||
                        fail "El perfil no se estabilizo correctamente"

                    log "Solicitud entregada a Chromium"
                    exit 0
                else
                    fail "Chromium rechazo el lanzamiento"
                fi
            fi
            sleep 0.5
        done

        fail "La solicitud no finalizo en el tiempo esperado"

    fi

    # No iniciar si hay enlaces residuales.
    for name in SingletonLock SingletonSocket SingletonCookie; do
        if [[ -e "$PROFILE/$name" || -L "$PROFILE/$name" ]]; then
            fail "Bloqueo residual detectado: $name"
        fi
    done

    log "Iniciando Chromium desde estado detenido"

    # Cerrar descriptor 9 en el hijo para evitar que el
    # navegador conserve flock durante toda su ejecucion.
    "$BROWSER" --user-data-dir="$PROFILE" "$@" 9>&- &

    CHILD=$!

    for ((i=0; i<60; i++)); do

        if [[ "$(main_count)" -gt 1 ]]; then
            fail "Multiples procesos principales detectados"
        fi

        if profile_ready && [[ "$(main_count)" -eq 1 ]]; then

            log "Chromium inicializado correctamente"

            flock -u 9
            exec 9>&-

            log "Bloqueo de inicializacion liberado"

            # Mantener el lanzador asociado al navegador,
            # pero sin conservar el bloqueo.
            wait "$CHILD"
            exit $?

        fi

        if ! kill -0 "$CHILD" 2>/dev/null; then
            fail "Chromium termino durante la inicializacion"
        fi

        sleep 0.5

    done

    fail "Tiempo de inicializacion agotado"
  '';

in
{
  environment.systemPackages = [
    chromiumSafe
  ];
}
