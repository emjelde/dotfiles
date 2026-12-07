# Dotfiles

This repository helps to capture my current workstation configuration and
automate the setup and update process using the
[Salt](https://docs.saltstack.com/en/latest/topics/states) configuration
management framework.

## Usage

Configuration changes that are managed by Salt can be applied by running
`./dotfiles apply`, this is usually the case for configuration referenced in
*sls* files. The other configuration not managed under Salt occurs in a
separate build process that is part of the initial Gentoo installation.

### Fresh install

The build command creates a Gentoo machine image using
[Packer](https://packer.io/intro).

Install Packer on Gentoo which currently requires accept keywords changes and
accepting its license (BUSL-1.1), you can add these as shown below:

```sh
echo dev-util/packer ~amd64 > /etc/portage/package.accept_keywords/packer
echo dev-util/packer BUSL-1.1 > /etc/portage/package.license/packer

# Install Packer
emerge dev-util/packer
```

Packer also provides additional
[install options](https://developer.hashicorp.com/packer/install).

The configuration uses the Packer plugin for QEMU and KVM:

```sh
# Install QEMU
emerge app-emulation/qemu

# Install the Packer QEMU plugin (as the user running the build)
packer plugins install github.com/hashicorp/qemu

# The build requires KVM, add the user running the build to the kvm group
gpasswd --add "$USER" kvm
```

Set a password for the user in `.env` (see `.env.example`), root has no
password, use sudo instead:

```sh
echo 'USER_PASSWORD=...' >> .env
```

Now run the build command:

```sh
./dotfiles build
```

This starts a staged build process that will create a Gentoo base system and
then reboot into that Gentoo base system to install and configure the packages
and copy the dotfiles.

Here's an overview of the process:

Starting with the `gentoo/gentoo-autobuild-vars` script the latest Gentoo
minimal install ISO is downloaded and used as the boot medium for Packer.
Packer will provision the base system using *gentoo/gentoo.pkr.hcl* along with the
scripts under *gentoo*. This will create the VM image *build/gentoo-iso*.

Next, the salt state is prepared using `salt/salt-top`. Packer then
boots the VM image *build/gentoo-iso* and using *salt/salt.pkr.hcl* Packer will
install and run Salt using the script `salt/salt-apply`. This will create the
VM image *build/gentoo-salt*.

The disk is encrypted with LUKS using a key file that is built into the kernel
on the EFI boot partition, so the system boots without a passphrase. The key
is only as safe as the boot partition, so keep it separate (on a USB drive for
example) for the encryption to protect anything. The key file is also saved as
*build/gentoo-iso/initramfs.key*.
