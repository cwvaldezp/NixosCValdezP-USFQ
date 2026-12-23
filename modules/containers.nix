{ ... }:

{
  # ============================================================
  # CONTENEDORES
  # ============================================================
  # Docker se utiliza como motor de contenedores para entornos
  # reproducibles de desarrollo y despliegue.
  #
  # El proyecto de titulacion AgenteHAProxy utilizara Docker
  # Compose para PostgreSQL y otros servicios que se incorporen
  # posteriormente.
  # ============================================================

  virtualisation.docker.enable = true;

  # Permite al usuario ejecutar Docker sin sudo.
  users.users.cvaldezp.extraGroups = [ "docker" ];
}
