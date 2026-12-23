# nixos-config

Flake con la configuración de NixOS de cvaldezp para dos equipos.

```
flake.nix                 nixpkgs nixos-26.05, un nixosConfiguration por equipo
modules/
  common.nix              Común: arranque, red, KDE Plasma 6, audio, usuario, locale,
                          zram, Nix (flakes + limpieza automática), gráficos Intel base
  packages.nix            Paquetes (incluye samloader-rs 2.2.0 e Insomnia 13 fijados)
  shell.nix               zsh, starship, zoxide, fzf, alias
  vpn-usfq.nix            GlobalProtect: vpn-usfq-connect / -disconnect / -status
  kerberos.nix            Kerberos USFQ.EDU.EC + DBeaver con JAAS
  keepass-backup.nix      Respaldo diario versionado de KeePassXC
  containers.nix          Docker
hosts/
  EC11G1052/              Dell: NVIDIA RTX A1000 (PRIME offload), monitoreo (Netdata + Nginx :8080)
  EC11G2322/              ThinkPad T16 Gen 4: LUKS + btrfs, thermald, fwupd, dual boot
INSTALAR-T16.md           Guía paso a paso para instalar en el T16
```

## Uso

```bash
sudo nixos-rebuild switch --flake ~/nixos-config#EC11G2322   # T16
sudo nixos-rebuild switch --flake ~/nixos-config#EC11G1052   # Dell
nix flake update                                              # actualizar nixpkgs
```

## Cambios respecto a /etc/nixos de EC11G1052

- La configuración pasó de canales a **flake**; los módulos son los mismos, sin cambios.
- Lo específico del Dell (NVIDIA, monitoreo GPU, btrfs, hostname) se movió a `hosts/EC11G1052/`.
- **Nuevo en ambos:** `nix.gc` semanal (borra generaciones de más de 14 días) y `auto-optimise-store`.
- No se incluyeron los archivos `*.backup*` / `*.bak*` de `/etc/nixos`.

## Migrar el Dell a este flake (opcional)

```bash
cp -r nixos-config ~/ && cd ~/nixos-config && git init && git add -A
sudo nixos-rebuild build --flake .#EC11G1052   # probar sin aplicar
sudo nixos-rebuild switch --flake .#EC11G1052
```

`/etc/nixos` sigue intacto como respaldo; si algo falla, eliges la generación anterior en systemd-boot.
