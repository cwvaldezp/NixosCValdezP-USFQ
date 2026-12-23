{ config, pkgs, ... }:

let
  dashboard = pkgs.runCommand "ec11g1052-dashboard" {} ''
    mkdir -p $out
    cp ${./monitoring/dashboard.html} $out/index.html
  '';

  gpuCollector = pkgs.replaceVars ./monitoring/gpu-collector.py {
    NVIDIA_SMI = "/run/current-system/sw/bin/nvidia-smi";
  };

in
{
  # ============================================================
  # NETDATA
  # ============================================================

  services.netdata = {
    enable = true;

    config = {
      web = {
        "bind to" = "127.0.0.1";
      };
    };
  };

  # ============================================================
  # DASHBOARD PARA IPAD
  # ============================================================

  services.nginx = {
    enable = true;

    virtualHosts."monitor-local" = {
      listen = [
        {
          addr = "0.0.0.0";
          port = 8080;
        }
      ];

      root = dashboard;

      locations."/" = {
        tryFiles = "$uri $uri/ /index.html";
      };

      # Netdata queda detrás de Nginx.
      locations."/netdata/" = {
        proxyPass = "http://127.0.0.1:19999/";
        proxyWebsockets = false;
      };

      # Collector NVIDIA.
      locations."/api/gpu" = {
        proxyPass = "http://127.0.0.1:18080/gpu";
      };
    };
  };

  # ============================================================
  # FIREWALL
  # ============================================================

  # El único servicio de monitoreo expuesto a la LAN es Nginx.
  networking.firewall.allowedTCPPorts = [
    8080
  ];

  # ============================================================
  # COLLECTOR NVIDIA
  # ============================================================

  systemd.services.gpu-monitor-collector = {
    description = "NVIDIA GPU Monitor Collector";

    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];

    serviceConfig = {
      Type = "simple";

      ExecStart =
        "${pkgs.python3}/bin/python3 ${gpuCollector}";

      Restart = "on-failure";
      RestartSec = "3s";

      PrivateTmp = true;
      NoNewPrivileges = true;
    };
  };
}
