timezone:
  timezone.system:
    - name: America/Los_Angeles

ntp:
  pkg.installed:
    - name: net-misc/chrony
  # Step the clock whenever it is off by more than a second, not only in the
  # first three updates, e.g. after a VM was paused
  file.replace:
    - name: /etc/chrony/chrony.conf
    - pattern: '^makestep\s.*$'
    - repl: 'makestep 1.0 -1'
    - require:
      - pkg: ntp
  service.running:
    - name: chronyd
    - enable: true
    - require:
      - pkg: ntp
    - watch:
      - file: ntp
