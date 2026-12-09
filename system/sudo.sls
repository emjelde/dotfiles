# Root has no password (see gentoo/09-system), members of wheel use sudo
sudo:
  pkg.installed:
    - name: app-admin/sudo
  file.managed:
    - name: /etc/sudoers.d/wheel
    - contents: '%wheel ALL=(ALL:ALL) ALL'
    - mode: '0440'
    - check_cmd: visudo -cf
    - require:
      - pkg: sudo
      - file: sudoers.d

sudoers.d:
  file.directory:
    - name: /etc/sudoers.d
    - mode: '0750'
