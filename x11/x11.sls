include:
  - ..portage

x11:
  pkg.installed:
    - name: x11-base/xorg-server

x11-progs:
  pkg.installed:
    - names:
      - x11-misc/xsel
    - require:
      - pkg: x11

# SLiM lives on as slim-fork (x11-misc/slim 1.4.0, https://slim-fork.sourceforge.io/).
# It is X11-only, so revisit the display manager if moving to Wayland.
# https://wiki.gentoo.org/wiki/Display_manager
x-dm:
  pkg.installed:
    - name: x11-misc/slim
    - require:
      - pkg: x11
  file.line:
    - name: /etc/conf.d/display-manager
    - content: DISPLAYMANAGER="slim"
    - match: DISPLAYMANAGER="xdm"
    - mode: replace
    - require:
      - pkg: x-dm
  service.running:
    - name: display-manager
    - enable: true
    - require:
      - pkg: x-dm

# Without a session chosen with F1, SLiM starts XSESSION (awesome). Its F1 list
# is otherwise read from /etc/X11/Sessions, which also has a generic Xsession
# that starts no window manager, so only offer awesome.
x-dm-sessiondir:
  file.replace:
    - name: /etc/slim.conf
    - pattern: '^(sessiondir\s.*)$'
    - repl: '#\1'
    - require:
      - pkg: x-dm

x-dm-sessions:
  file.line:
    - name: /etc/slim.conf
    - mode: ensure
    - after: '^#sessions\s'
    - content: 'sessions            awesome'
    - require:
      - file: x-dm-sessiondir

# Logins need elogind for XDG_RUNTIME_DIR and OpenRC user services,
# pam_elogind expects it to be running. It starts dbus as well.
elogind:
  service.running:
    - enable: true
    - require:
      - pkg: x11

# TODO look into using .Xresources instead
# https://superuser.com/questions/243914/xresources-or-xdefaults
x-defaults:
  file.managed:
    - name: {{ grains.user_home }}/.Xdefaults
    - source: salt://dotfiles/x11/Xdefaults
    - user: {{ grains.user }}
    - group: {{ grains.user }}
    - template: jinja
    - require:
      - pkg: x11

x-lock:
  pkg.installed:
    - name: x11-misc/xlockmore
    - require:
      - portage_config: x-lock
  portage_config.flags:
    - names:
      # The GTK 2 front-end (xglock) currently doesn't build and isn't needed
      - x11-misc/xlockmore:
        - use:
          - -gtk
    - require:
      - eselect: profile
  file.accumulated:
    - name: .Xdefaults
    - filename: {{ grains.user_home }}/.Xdefaults
    - text: |
        XLock.dpmsoff: 600
        XLock.font: -*-helvetica-medium-r-*-*-20-*-*-*-*-*-*
        XLock.mode: tetris
        XLock.usefirst: true
    - require:
      - pkg: x-lock
    - require_in:
      - file: x-defaults

x-defaults-colors:
  file.accumulated:
    - name: .Xdefaults
    - filename: {{ grains.user_home }}/.Xdefaults
    - text: |
        *color4:  #3465A4
        *color12: #6495ed
    - require_in:
      - file: x-defaults

x-modmap:
  pkg.installed:
    - name: x11-apps/xmodmap
  file.managed:
    - name: {{ grains.user_home }}/.Xmodmap
    - source: salt://dotfiles/x11/Xmodmap
    - user: {{ grains.user }}
    - group: {{ grains.user }}
    - require:
      - pkg: x11
