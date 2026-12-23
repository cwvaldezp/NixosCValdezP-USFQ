{ config, lib, pkgs, ... }:

{
  # ============================================================
  # KERBEROS - ACTIVE DIRECTORY USFQ
  # ============================================================
  security.krb5 = {
    enable = true;

    settings = {
      libdefaults = {
        default_realm = "USFQ.EDU.EC";

        # Descubrir KDC y realm mediante DNS de Active Directory
        dns_lookup_kdc = true;
        dns_lookup_realm = true;

        # Recomendado para clientes
        rdns = false;
        forwardable = true;
      };

      domain_realm = {
        ".usfq.edu.ec" = "USFQ.EDU.EC";
        "usfq.edu.ec" = "USFQ.EDU.EC";
      };
    };
  };

  # security.krb5.enable habilita por defecto security.pam.krb5.enable,
  # lo que mete pam_krb5/pam_ccreds en el login y en la lock screen de
  # KDE. Si no estamos en red USFQ, el lookup DNS del KDC se queda
  # colgado varios segundos antes de fallar, dando la sensacion de que
  # la lock screen no responde al Enter. Kerberos aqui solo se usa a
  # mano (kinit) para DBeaver/VPN, asi que lo desacoplamos del login.
  security.pam.krb5.enable = false;

  # ============================================================
  # JAAS - SQL SERVER JDBC / DBEAVER
  # ============================================================
  environment.etc."dbeaver/sqljdbc-jaas.conf".text = ''
    SQLJDBCDriver {
      com.sun.security.auth.module.Krb5LoginModule required
      useTicketCache=true
      doNotPrompt=true;
    };
  '';

  # ============================================================
  # DBEAVER - INTEGRACIÓN KERBEROS / JAAS
  # ============================================================

  environment.systemPackages =
    let
      dbeaverKerberos = pkgs.writeShellScriptBin "dbeaver-kerberos" ''
        export JAVA_TOOL_OPTIONS="-Djava.security.auth.login.config=/etc/dbeaver/sqljdbc-jaas.conf"
        exec ${pkgs.dbeaver-bin}/bin/dbeaver "$@"
      '';

      dbeaverKerberosDesktop = pkgs.makeDesktopItem {
        name = "dbeaver-kerberos";
        desktopName = "DBeaver";
        genericName = "Universal Database Manager";
        comment = "Universal Database Manager with Kerberos authentication";
        exec = "env NO_AT_BRIDGE=1 dbeaver-kerberos %U";
        icon = "dbeaver";
        categories = [ "Development" "IDE" ];
        startupWMClass = "DBeaver";
        keywords = [
          "Database"
          "SQL"
          "IDE"
          "JDBC"
          "ODBC"
          "Kerberos"
          "PostgreSQL"
          "Oracle"
          "SQL Server"
        ];
        mimeTypes = [ "application/sql" ];
      };
    in
    [
      dbeaverKerberos
      dbeaverKerberosDesktop
    ];
}
