# OmaCenter

OmaCenter is a modular Omarchy 4.5 / 4.6+ shell control center. It brings everyday system controls into one frosted tile grid, with expandable sub-panels for controls that need more room.

![OmaCenter panel open, showing Wi-Fi, Bluetooth, Tailscale, microphone, media controls, battery, Do Not Disturb, screenshot, theme, display, night light, and sound sliders](preview.png)

## Features

- **Connectivity**: Wi-Fi, Bluetooth, Tailscale, and microphone toggles with expandable Wi-Fi and Bluetooth panels.
- **Focus & Media**: Do Not Disturb, battery and power profiles, quick theme switching, screenshot capture tools, sound-output selection, and per-player MPRIS media controls with album art.
- **System Sliders**: Display brightness and monitor controls, night-light color temperature warmth, and PipeWire output volume.
- **Omarchy-native motion & theming**: Follows your active Omarchy theme, font scaling, RTL layout, and `omarchy toggle animations` live.
- **Modular architecture**: Modules are discovered from `modules/*/module.json` and validated by `layout_manager.py`.

## Install

Install with Omarchy's plugin manager:

```bash
omarchy plugin add https://github.com/SaifOmar/OmaCenter.git --enable
omarchy bar put so.omacenter --section right
```

If the bar widget does not appear immediately, restart the shell:

```bash
omarchy restart shell
```

## Update

```bash
omarchy plugin update so.omacenter
```

## Dependencies

OmaCenter runs inside `omarchy-shell` (Omarchy 4.5 / 4.6+) and uses built-in Omarchy commands and standard desktop utilities:

- **Python 3**: Runs `layout_manager.py` to validate and lay out `modules/*/module.json`.
- **Omarchy CLI & Quickshell services**: `omarchy-shell`, `omarchy-bluetooth-power`, `omarchy-brightness-display`, `omarchy-hyprland-monitor-scaling`, `omarchy-powerprofiles-list`, `omarchy-powerprofiles-set`, `omarchy-theme-current`, `omarchy-theme-switcher`, `omarchy-theme-set`, `omarchy-toggle-nightlight`, `omarchy-toggle-notification-silencing`, plus Quickshell's `Pipewire`, `Mpris`, and `UPower` services.
- **Optional utilities**: `hyprctl` (display modes and night-light temperature), `pactl` (per-app audio routing), `tailscale` (Tailscale toggle). Unavailable utilities degrade gracefully.

## Security & Privacy

No sudo or pkexec is required. Commands run directly as unprivileged argument arrays without shell interpolation, all dynamic UI text renders as `Text.PlainText`, background polling pauses while the panel is closed, and `layout_manager.py` validates module descriptors against path traversal.

## Removal

```bash
omarchy plugin remove so.omacenter
```

If needed, restart the shell with `omarchy restart shell`.

## Development

Run the layout-manager unit tests from the repository root:

```bash
python3 -m unittest discover -s tests
```

## License

MIT — see [LICENSE](LICENSE).
