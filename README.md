# CN45 Security (Noctalia v5 plugin)

Needs Noctalia >= 5.4.0 (plugin API 43).

## Install
1. Extract, then as a normal user:

       git clone https://github.com/Suparman45/cn45_security.git
       cd cn45_security
       chmod +x ./install.sh
       ./install.sh

3. Enable the Noctalia polkit agent in `~/.config/noctalia/config.toml`
   (if `[shell]` already exists, just add the line):

       [shell]
       polkit_agent = true

   Remove other agents (hyprpolkitagent, polkit-gnome, polkit-kde) from autostart,
   then restart Noctalia or log out and back in.

4. Enable the plugin (or use Settings > Plugins). When upgrading, disable then
   enable it again, because the manifest changed:

       noctalia msg plugins enable suparman45/cn45-security

5. Add the "CN45 Security" widget to the bar through the Add widget picker.

## Open / close
The panel takes keyboard focus as soon as it opens. Close it with any of:

- `Esc`
- clicking outside the panel
- the X button
- a compositor keybind (below)

Closing the panel does not stop a running task. Output is kept, a notification
is sent when it finishes, and reopening the panel shows the log again.

## Hyprland keybinds

Hyprland Lua config:

    hl.bind("SUPER + SHIFT + Z", hl.dsp.exec_cmd("noctalia msg panel-toggle suparman45/cn45-security:panel"))
    hl.bind("SUPER + SHIFT + X", hl.dsp.exec_cmd("noctalia msg panel-close suparman45/cn45-security:panel"))

hyprlang (`hyprland.conf`):

    bind = SUPER SHIFT, Z, exec, noctalia msg panel-toggle suparman45/cn45-security:panel
    bind = SUPER SHIFT, X, exec, noctalia msg panel-close suparman45/cn45-security:panel

`panel-toggle` alone is enough to open and close. `panel-open` and `panel-close`
are there if you want separate keys. Placement, position and layer can be changed
in Settings > Plugins (gear icon).

## Uninstall

    noctalia msg plugins disable suparman45/cn45-security
    rm -rf ~/.local/share/noctalia/plugins/cn45-security
    sudo rm -r /usr/lib/cn45 /usr/share/polkit-1/actions/org.cn45.security.policy

Uninstalling does not revert hardening (sysctl, ufw, ssh, audit).

## Notes
- Do not restart Noctalia while a task is running.
- Full Scan quarantine: `/var/lib/cn45/quarantine`. Quick Scan never moves files.
- AppArmor needs an `lsm=` kernel parameter that includes `apparmor`.
