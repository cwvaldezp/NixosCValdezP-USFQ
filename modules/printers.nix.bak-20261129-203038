
{ pkgs, ... }:

{
  # ==========================================================
  # SERVICIO DE IMPRESION CUPS
  # ==========================================================

  services.printing = {
    enable = true;

    drivers = [
      pkgs.epson-escpr
    ];
  };

  # ==========================================================
  # IMPRESORA EPSON ECOTANK L4160
  # ==========================================================

  hardware.printers = {
    ensurePrinters = [
      {
        name = "L4160_Series";
        location = "Casa";
        description = "Epson EcoTank L4160";

        deviceUri = "ipp://192.168.100.71:631/ipp/print";

        model = "epson-inkjet-printer-escpr/Epson-L4160_Series-epson-escpr-en.ppd";

        ppdOptions = {
          PageSize = "A4";
        };
      }
    ];

    ensureDefaultPrinter = "L4160_Series";
  };

  # ==========================================================
  # DESCUBRIMIENTO DE DISPOSITIVOS EN LA RED
  # ==========================================================

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  # ==========================================================
  # SOPORTE DE ESCANER
  # ==========================================================

  hardware.sane.enable = true;

  # ==========================================================
  # APLICACIONES DE ESCANEO KDE
  # ==========================================================

  environment.systemPackages = with pkgs; [
    sane-backends
    kdePackages.skanpage
  ];
}
