# Night Mode for Noctalia

A **Noctalia v5** plugin (developed with v5.4.1, updated for v5.8), based on the official Luau example. This is not a QML plugin for Noctalia Shell v4. The current plugin interface is in Italian.

- Adjustable color temperature from 1500 to 6400 K, with an Apply button to avoid continuous settings writes while dragging the slider.
- Persistent manual on/off controls; “Riprendi routine” (Resume schedule) restores scheduled operation.
- Custom start/end times in HH:MM format, including overnight schedules, or sunset-to-sunrise scheduling.
- Bar widget, Control Center shortcut, and dedicated panel.
- Settings saved by the native service and shared with Noctalia’s built-in night light controls.

## Requirements

- Noctalia v5.8 or newer (verified on v5.8.0). On/off uses the native `noctalia.nightlight` API for an immediate effect and also saves the settings, so the state survives restarts.
- A Wayland session and compositor with gamma control support.
- Git to download the project; Python 3 and Luau are only needed for tests.

## Installation

Clone the repository and keep it in your chosen directory: the local symlink points to these files.

```sh
git clone https://github.com/mttbrbr/noctalia-plugin-night-mode.git
cd noctalia-plugin-night-mode
```

With Noctalia running, run these commands from the project directory:

```sh
mkdir -p ~/.local/share/noctalia/plugins
ln -s "$PWD" ~/.local/share/noctalia/plugins/night-mode
noctalia msg plugins enable mttbrbr/night-mode
```

In **Settings → Control Center → Shortcuts**, add `mttbrbr/night-mode:night`. Click to toggle on/off; right-click to open the panel. The highlighted button indicates that the service is enabled, including during the daytime portion of a schedule.

In **Settings → Bar**, add the `mttbrbr/night-mode:widget` widget. Click to open the panel; right-click to toggle on/off. The displayed value is the configured night temperature, not the instantaneous temperature during a transition.

You can also open the panel without a widget:

```sh
noctalia msg panel-toggle mttbrbr/night-mode:panel
```

For a compositor keybinding, with the widget loaded:

```sh
noctalia msg plugin mttbrbr/night-mode:widget all toggle
```

## Updating and removal

To update, run `git pull --ff-only` in the project directory, then disable and re-enable the plugin in Noctalia settings.

To remove it, first turn off the filter in the panel and remove the widget and shortcut from settings, then run:

```sh
noctalia msg plugins disable mttbrbr/night-mode
rm ~/.local/share/noctalia/plugins/night-mode
```

The `rm` command removes only the symlink created during installation.

## Schedules and monitors

For sunset scheduling, first configure your location in Noctalia settings using manual coordinates, an address, or automatic location. Solar scheduling requires a valid location. The plugin does not automatically enable IP-based location lookup.

Schedules use Noctalia’s **global** settings (`location.sunset`, `location.sunrise`, `location.custom_schedule`), which also affect automatic theme scheduling. Native transitions last one hour, centered on sunrise/sunset or your chosen times. Manual actions apply immediately and remain in effect until you select “Riprendi routine” (Resume schedule). Applying a temperature also sets the neutral daytime temperature to 6500 K.

Color correction is handled by the native Night Light service on all outputs supporting `wlr-gamma-control`. No wlsunset/hyprsunset processes are needed; other running gamma managers may conflict. Actual support depends on the compositor and drivers and is not guaranteed for every display or HDR setup. The plugin does not simulate the filter with an overlay.

Disabling the plugin removes its controls but preserves native service settings. To also remove the filter, turn it off in the panel first, or run `noctalia msg nightlight-disable` and set `nightlight.force` to `false`.

## Validation

```sh
noctalia plugins lint .
luau-compile control.luau panel.luau shortcut.luau widget.luau
python3 tests/run.py /path/to/luau
```

Tests with mocked APIs (including TOML parsing of `config-set` values, so unquoted strings fail as they do in Noctalia) cover manual toggling, IPC failures, time validation, overnight scheduling, solar mode selection, resuming the schedule, and temperature changes. Visual verification and monitor hotplug testing require an active Noctalia session.

References: [official example](https://github.com/noctalia-dev/official-plugins/tree/main/example), [Night Light](https://docs.noctalia.dev/noctalia/services/night-light/), [Location](https://docs.noctalia.dev/noctalia/services/location/), [plugin installation](https://docs.noctalia.dev/noctalia/plugins/).
