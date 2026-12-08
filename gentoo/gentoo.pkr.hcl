# Gentoo Linux (iso)

variable "chroot_source" {
  type = string
  default = "/tmp"
}

variable "cpuflags" {
  type = string
}

variable "cpus" {
  type = number
}

variable "gentoo_keyring" {
  type = string
}

variable "gentoo_mirrors" {
  type = string
}

variable "gentoo_release_mirror" {
  type = string
}

variable "gentoo_rsync_mirror" {
  type = string
}

variable "gentoo_stage" {
  type = string
}

variable "headless" {
  type = bool
  default = true
}

variable "iso_checksum" {
  type = string
}

variable "iso_url" {
  type = string
}

variable "memory" {
  type = number
}

variable "output_directory" {
  type = string
}

variable "root_volume_group" {
  type = string
  default = "roflpc"
}

variable "ssh_username" {
  type = string
  default = "root"
}

variable "ssh_password" {
  type = string
  sensitive = true
}

variable "user_password" {
  type = string
  sensitive = true
}

variable "vm_source" {
  type = string
  default = "/tmp"
}

source "qemu" "gentoo-iso" {
  vm_name = "gentoo-iso"
  output_directory = var.output_directory
  # Fail rather than silently fall back to software emulation (tcg)
  accelerator = "kvm"
  # Pass through the host CPU features, e.g. AES-NI for the LUKS disk
  cpu_model = "host"
  cpus = var.cpus
  memory = var.memory
  # The qcow2 image only grows as it's used. The root volume gets half.
  disk_size = "80G"
  disk_interface = "virtio"
  net_device = "virtio-net"
  headless = var.headless
  iso_url = var.iso_url
  iso_checksum = var.iso_checksum
  ssh_username = var.ssh_username
  ssh_password = var.ssh_password
  # The minimal ISO boots through GRUB. Edit the default entry, move to the end
  # of its linux line and append the livecd-tools options that start sshd and
  # set the root password, then boot with F10. The editor opens on a setparams
  # line followed by a blank line and the search line, so linux is 3 lines down.
  boot_wait = "5s"
  boot_command = [
    "e<down><down><down><end>",
    " dosshd passwd=${var.ssh_password}",
    "<f10>"
  ]
  shutdown_command = "shutdown -h now"
}

build {
  description = "Gentoo Linux (iso)"

  sources = [
    "qemu.gentoo-iso"
  ]

  provisioner "file" {
    sources = [
      "kernel",
      "portage"
    ]
    destination = var.vm_source
  }

  provisioner "file" {
    source = var.gentoo_keyring
    destination = "${var.vm_source}/gentoo-release.asc"
  }

  provisioner "shell" {
    environment_vars = [
      "BOOT_DEVICE=/dev/vda1",
      "BTRFS_MOUNT_POINT=/mnt/btrfs",
      "CHROOT_SOURCE=${var.chroot_source}",
      "CPUS=${var.cpus}",
      "CPU_FLAGS_X86=${var.cpuflags}",
      "GENTOO_KEYRING=${var.vm_source}/gentoo-release.asc",
      "GENTOO_MIRRORS=${var.gentoo_mirrors}",
      "GENTOO_MOUNT_POINT=/mnt/gentoo",
      "GENTOO_STAGE=${var.gentoo_stage}",
      "LUKS_DEVICE=/dev/vda2",
      "RELEASE_MIRROR=${var.gentoo_release_mirror}",
      "ROOT_DEVICE=/dev/${var.root_volume_group}/root",
      "ROOT_VOLUME_GROUP=${var.root_volume_group}",
      "RSYNC_MIRROR=${var.gentoo_rsync_mirror}",
      "SWAP_DEVICE=/dev/${var.root_volume_group}/swap",
      "USER_PASSWORD=${var.user_password}",
      "VM_SOURCE=${var.vm_source}"
    ]

    scripts = [
      "gentoo/01-partition",
      "gentoo/02-stage3",
      "gentoo/03-mounts",
      "gentoo/04-resolvconf",
      "gentoo/05-portage",
      "gentoo/06-fstab",
      "gentoo/07-kernel",
      "gentoo/08-network",
      "gentoo/09-system"
    ]
  }

  provisioner "file" {
    source = "/dev/shm/initramfs.key"
    destination = "${var.output_directory}/initramfs.key"
    direction = "download"
  }

  # Key for the salt build to log in as root, see gentoo/09-system
  provisioner "file" {
    source = "/dev/shm/root_ssh_key"
    destination = "${var.output_directory}/root_ssh_key"
    direction = "download"
  }
}
