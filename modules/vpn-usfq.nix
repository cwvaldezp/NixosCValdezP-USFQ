{ pkgs, ... }:

let
  vpnConnect = pkgs.writeShellScriptBin "vpn-usfq-connect" ''
    echo "========================================"
    echo "        VPN USFQ - GlobalProtect"
    echo "========================================"
    echo
    echo "Conectando a vpn.usfq.edu.ec..."
    echo

    sudo ${pkgs.gpclient}/bin/gpclient connect vpn.usfq.edu.ec

    EXIT_CODE=$?

    echo

    if [ "$EXIT_CODE" -eq 0 ]; then
      ${pkgs.libnotify}/bin/notify-send \
        "VPN USFQ" \
        "La conexión VPN ha finalizado."
    else
      ${pkgs.libnotify}/bin/notify-send \
        "VPN USFQ" \
        "La conexión terminó con código $EXIT_CODE."
    fi

    echo
    echo "Presiona Enter para cerrar..."
    read
  '';

  vpnDisconnect = pkgs.writeShellScriptBin "vpn-usfq-disconnect" ''
    echo "Desconectando VPN USFQ..."

    sudo ${pkgs.gpclient}/bin/gpclient disconnect

    EXIT_CODE=$?

    if [ "$EXIT_CODE" -eq 0 ]; then
      ${pkgs.libnotify}/bin/notify-send \
        "VPN USFQ" \
        "VPN desconectada."
    else
      ${pkgs.libnotify}/bin/notify-send \
        "VPN USFQ" \
        "No se pudo desconectar la VPN."
    fi
  '';

  vpnStatus = pkgs.writeShellScriptBin "vpn-usfq-status" ''
    echo "========================================"
    echo "          Estado VPN USFQ"
    echo "========================================"
    echo

    if ${pkgs.iproute2}/bin/ip link show tun0 >/dev/null 2>&1; then
      echo "Estado: CONECTADA"
      echo
      ${pkgs.iproute2}/bin/ip -br addr show tun0

      echo
      echo "Rutas por VPN:"
      ${pkgs.iproute2}/bin/ip route show dev tun0
    else
      echo "Estado: DESCONECTADA"
    fi

    echo
    echo "Presiona Enter para cerrar..."
    read
  '';

  desktopConnect = pkgs.makeDesktopItem {
    name = "vpn-usfq-connect";
    desktopName = "VPN USFQ - Conectar";
    comment = "Conectar a la VPN GlobalProtect de USFQ";
    icon = "network-vpn";
    exec = "${pkgs.kdePackages.konsole}/bin/konsole -e ${vpnConnect}/bin/vpn-usfq-connect";
    categories = [ "Network" ];
    keywords = [ "VPN" "USFQ" "GlobalProtect" ];
  };

  desktopDisconnect = pkgs.makeDesktopItem {
    name = "vpn-usfq-disconnect";
    desktopName = "VPN USFQ - Desconectar";
    comment = "Desconectar la VPN GlobalProtect de USFQ";
    icon = "network-vpn-disconnected";
    exec = "${pkgs.kdePackages.konsole}/bin/konsole -e ${vpnDisconnect}/bin/vpn-usfq-disconnect";
    categories = [ "Network" ];
    keywords = [ "VPN" "USFQ" "GlobalProtect" ];
  };

  desktopStatus = pkgs.makeDesktopItem {
    name = "vpn-usfq-status";
    desktopName = "VPN USFQ - Estado";
    comment = "Consultar el estado de la VPN USFQ";
    icon = "network-vpn";
    exec = "${pkgs.kdePackages.konsole}/bin/konsole -e ${vpnStatus}/bin/vpn-usfq-status";
    categories = [ "Network" ];
    keywords = [ "VPN" "USFQ" "GlobalProtect" ];
  };

in
{
  environment.systemPackages = [
    vpnConnect
    vpnDisconnect
    vpnStatus

    desktopConnect
    desktopDisconnect
    desktopStatus
  ];
}
