# Instalar NixOS en el ThinkPad T16 (EC11G2322)

Instalación **manual por terminal** (no Calamares), para replicar el mismo esquema que EC11G1052:
btrfs con subvolúmenes `@root`, `@home`, `@nix` — y además cifrado LUKS.

**Estado del disco (verificado 2026-10-07):**

```
nvme0n1p1  EFI Windows   100 MB   ← NO TOCAR
nvme0n1p2  MSR            16 MB   ← NO TOCAR
nvme0n1p3  C: Windows  748,2 GB   ← NO TOCAR
(libre)                204,8 GB   ← aquí va NixOS
nvme0n1p4  Recovery     0,7 GB   ← NO TOCAR
```

Al terminar:

```
nvme0n1p5  EFI-NIXOS     1 GB  FAT32  -> /boot
nvme0n1p6  nixos-luks  ~204 GB LUKS2 -> btrfs (@root, @home, @nix)
```

---

## 0. Antes de empezar

- [ ] Respaldo verificado en `D:\RespaldoWindowsUSFQ\2026-10-07\` ✅
- [ ] USB con la ISO de NixOS 26.05 (Rufus: GPT / UEFI). La **mínima** basta; la gráfica también sirve.
- [ ] Esta carpeta `nixos-config/` copiada al disco Seagate (D:) o a otro USB.
- [ ] Laptop conectada al cargador.
- [ ] Cable Ethernet o red Wi-Fi a mano (el instalador descarga paquetes).

## 1. BIOS

Encender → **F1** → *Security → Secure Boot* → **Off** → guardar (F10).
Reiniciar → **F12** → elegir el USB.

## 2. Red y root

```bash
sudo -i
# Wi-Fi (si no hay cable):
nmcli device wifi connect "NOMBRE_RED" password "CLAVE"
ping -c 2 nixos.org
```

## 3. Identificar el disco — VERIFICAR ANTES DE SEGUIR

```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL
sgdisk -p /dev/nvme0n1
```

Debe verse p1 (100M vfat), p2 (16M), p3 (~748G ntfs), p4 (~700M ntfs) y **~204,8 GiB libres**.
Si el disco no se llama `nvme0n1` o las particiones no coinciden, **detente**.

## 4. Crear particiones (solo en el espacio libre)

```bash
# p5: ESP de NixOS, 1 GB  ("0" = inicio del bloque libre más grande)
sgdisk -n 5:0:+1G -t 5:ef00 -c 5:EFI-NIXOS /dev/nvme0n1
# p6: resto del espacio libre para LUKS
sgdisk -n 6:0:0   -t 6:8309 -c 6:nixos-luks /dev/nvme0n1
partprobe /dev/nvme0n1
lsblk -o NAME,SIZE,TYPE,PARTLABEL /dev/nvme0n1
```

Comprueba que p5 ≈ 1G y p6 ≈ 203,8G, y que p1–p4 siguen iguales.

## 5. Cifrado, sistema de archivos y montaje

```bash
# LUKS2 — elige una frase de paso que no olvides (se pide en cada arranque)
cryptsetup luksFormat --type luks2 /dev/nvme0n1p6
cryptsetup open /dev/nvme0n1p6 cryptroot

# btrfs + subvolúmenes (igual que EC11G1052)
mkfs.btrfs -L nixos /dev/mapper/cryptroot
mount /dev/mapper/cryptroot /mnt
btrfs subvolume create /mnt/@root
btrfs subvolume create /mnt/@home
btrfs subvolume create /mnt/@nix
umount /mnt

mount -o subvol=@root,compress=zstd /dev/mapper/cryptroot /mnt
mkdir -p /mnt/{home,nix,boot}
mount -o subvol=@home,compress=zstd         /dev/mapper/cryptroot /mnt/home
mount -o subvol=@nix,compress=zstd,noatime  /dev/mapper/cryptroot /mnt/nix

# ESP de NixOS
mkfs.fat -F 32 -n EFI-NIXOS /dev/nvme0n1p5
mount -o fmask=0077,dmask=0077 /dev/nvme0n1p5 /mnt/boot
```

## 6. Configuración

```bash
# Genera hardware-configuration.nix con los UUID y el dispositivo LUKS
nixos-generate-config --root /mnt

# Copiar este flake desde el disco Seagate (NTFS) o el USB:
mkdir -p /media && mount /dev/sdX1 /media          # usa lsblk para ver cuál es
cp -r /media/RUTA/nixos-config /mnt/etc/nixos/
umount /media

# Reemplazar el marcador por el hardware-configuration real
cp /mnt/etc/nixos/hardware-configuration.nix /mnt/etc/nixos/nixos-config/hosts/EC11G2322/

# Revisar que incluya boot.initrd.luks.devices y los subvolúmenes:
grep -nE 'luks|subvol|fsType' /mnt/etc/nixos/nixos-config/hosts/EC11G2322/hardware-configuration.nix
# Revisar el stateVersion que generó el instalador y que coincida con hosts/EC11G2322/default.nix:
grep stateVersion /mnt/etc/nixos/configuration.nix
```

> Los flakes solo ven archivos rastreados por git si la carpeta es un repo git.
> Si copiaste la carpeta con `.git`, haz `git add -A` dentro antes de instalar.

## 7. Instalar

```bash
cd /mnt/etc/nixos/nixos-config
nixos-install --flake .#EC11G2322
# Al final pide la contraseña de root.

# Contraseña del usuario:
nixos-enter --root /mnt -c 'passwd cvaldezp'
```

## 8. Reiniciar

```bash
umount -R /mnt
cryptsetup close cryptroot
reboot
```

Retira el USB. Debe aparecer systemd-boot → NixOS → pedir la frase LUKS → SDDM/KDE.
Para Windows: **F12** al encender → *Windows Boot Manager*.

---

## Después de instalar

### Mover el flake a tu home y usarlo

```bash
sudo mv /etc/nixos/nixos-config ~/nixos-config && sudo chown -R cvaldezp:users ~/nixos-config
cd ~/nixos-config && git init && git add -A && git commit -m "Configuración inicial T16"
sudo nixos-rebuild switch --flake ~/nixos-config#EC11G2322
```

### (Opcional) Windows en el menú de systemd-boot

La ESP de Windows es otra partición, así que systemd-boot no la ve sola.
1. En `hosts/EC11G2322/default.nix` descomenta solo `edk2-uefi-shell.enable = true;`, haz `nixos-rebuild switch` y reinicia.
2. En el menú elige **EFI Shell** y ejecuta `map -c`. Busca el `HDxx` cuyo `ls HDxx:\EFI` muestre `Microsoft`.
3. Descomenta el bloque `windows."11"` con ese `efiDeviceHandle` y vuelve a hacer `nixos-rebuild switch`.

### Crecer NixOS en el futuro

1. En Windows: reducir C: (Administración de discos). El espacio queda **antes** de p5.
2. En NixOS: crear una partición nueva en ese espacio, `cryptsetup luksFormat` + `open`,
   agregarla en `boot.initrd.luks.devices`, y `btrfs device add /dev/mapper/<nombre> /`.

### Secure Boot

Con Secure Boot apagado, Intune puede marcar el equipo como no conforme en Windows.
Opción futura: [lanzaboote](https://github.com/nix-community/lanzaboote) para usar Secure Boot con NixOS.
