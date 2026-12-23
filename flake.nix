{
  description = "Configuración NixOS de cvaldezp — Dell EC11G1052 y ThinkPad T16 EC11G2322";

  # ============================================================
  # Mismo canal que usa hoy EC11G1052 (nixos-26.05).
  # La versión exacta queda fijada en flake.lock tras el primer build.
  # ============================================================
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  };

  outputs = { nixpkgs, ... }:
    let
      mkHost = hostDir: nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./modules/common.nix
          hostDir
        ];
      };
    in
    {
      nixosConfigurations = {
        # Dell (Raptor Lake + NVIDIA RTX A1000), btrfs sin cifrar
        EC11G1052 = mkHost ./hosts/EC11G1052;

        # Lenovo ThinkPad T16 Gen 4 (Core Ultra 7 255U), btrfs sobre LUKS
        EC11G2322 = mkHost ./hosts/EC11G2322;
      };
    };
}
