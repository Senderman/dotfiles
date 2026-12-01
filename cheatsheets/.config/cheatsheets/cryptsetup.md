# Create a key file

```bash
dd bs=512 count=4 if=/dev/random iflag=fullblock | install -m 0600 /dev/stdin /etc/cryptsetup-keys.d/cryptlvm.key
```

# Add key to the existing lvm

```bash
cryptsetup -v luksAddKey /dev/sda3 /etc/cryptsetup-keys.d/cryptlvm.key
```

# Format LUKS partition with argon2id keyslot for GRUB

This is needed since the default parameters in GRUB wouldn't work because GRUB cannot allocate 1GB of RAM
So we strip pbkdf memory allocation to 256 MB

```bash
cryptsetup luksFormat --type luks2 --cipher aes-xts-plain64 --key-size 512 --hash sha256 --sector-size 512 --pbkdf argon2id --pbkdf-memory 262144 --pbkdf-parallel 1 --iter-time 4000 /dev/nvme0n1p5
```

# Add argon2id keyslot for GRUB to an existing LUKS partition

```bash
cryptsetup luksAddKey --pbkdf argon2id --pbkdf-memory 262144 --pbkdf-parallel 1 --iter-time 4000 /dev/nvme0n1p5
```

