include:
  - ..bash

ssh:
  file.managed:
    - name: {{ grains.user_home }}/.ssh/config
    - source: salt://dotfiles/ssh/config
    - user: {{ grains.user }}
    - group: {{ grains.user }}
    - makedirs: true
    - template: jinja

ssh-variables:
  file.accumulated:
    - name: .bashrc
    - filename: {{ grains.user_home }}/.bashrc
    - text: |
        ## SSH

        # Use gpg-agent for SSH authentication, unless another agent is already
        # set, e.g. one forwarded with ssh -A
        if [ -z "$SSH_AUTH_SOCK" ]; then
          export SSH_AUTH_SOCK=$(gpgconf --list-dirs agent-ssh-socket)
        fi
    - require_in:
      - file: bashrc

sshfs:
  pkg.installed:
    - name: net-fs/sshfs
    - require_in:
      - file: fuse-conf

fuse-conf:
  file.line:
    - name: /etc/fuse.conf
    - content: user_allow_other
    - match: '#user_allow_other'
    - mode: replace

{# The host key is given in full rather than as a fingerprint, so nothing is
   fetched from the host when the state is applied. #}
{% macro ssh(host, enc, key, identityfile, username) %}
ssh-{{ host }}:
  ssh_known_hosts.present:
    - name: {{ host }}
    - user: {{ grains.user }}
    - enc: {{ enc }}
    - key: {{ key }}
    - hash_known_hosts: false
    - require:
      - file: ssh

ssh-{{ host }}-config:
  file.accumulated:
    - name: .ssh/config
    - filename: {{ grains.user_home }}/.ssh/config
    - text: |
        Host {{ host }}
        HostName {{ host }}
        Port 22
        User {{ username }}
        IdentityFile {{ grains.user_home }}/.ssh/{{ identityfile }}
    - require_in:
      - file: ssh
      - ssh_known_hosts: ssh-{{ host }}

ssh-{{ host }}-identity:
  file.managed:
    - name: {{ grains.user_home }}/.ssh/{{ identityfile }}
    - source: salt://dotfiles/ssh/{{ identityfile }}
    - user: {{ grains.user }}
    - group: {{ grains.user }}
    - mode: 644
    - makedirs: true
    - require_in:
      - file: ssh-{{ host }}-config
{% endmacro %}

{# github.com ED25519 host key, SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU
   https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints #}
{{ ssh(host='github.com',
       enc='ssh-ed25519',
       key='AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl',
       identityfile='github.pub',
       username='emjelde')
}}
