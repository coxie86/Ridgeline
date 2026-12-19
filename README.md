# Ridgeline 3D

[Get the latest release](https://github.com/coxie86/Ridgeline/releases/latest)

For Linux x86-64, extract the Linux ZIP, open a terminal inside Ridgeline and run `sh play.sh`. The engine is included. Press Space to deploy and Home to centre the view.

For Faugus, use the Windows ZIP. To patch an existing Windows 0.4 installation, close the game, back up Ridgeline.pck and replace it with the file from CameraFix.zip.

## Optional automatic downloads on Linux

Requires GitHub CLI (gh), unzip and a systemd user session. Sign into GitHub using `gh auth login` with your browser. In a terminal run

```sh
gh repo clone coxie86/Ridgeline "$HOME/Ridgeline-tools" && sh "$HOME/Ridgeline-tools/release-tools/setup.sh"
```

The script downloads the latest Linux ZIP immediately and checks hourly while signed in to Linux. It keeps earlier versions in ~/Downloads/Ridgeline and never launches or installs games. It requires gh to remain authenticated. To stop future checks run `systemctl --user disable --now ridgeline-download.timer`.

## Development

Open game/project.godot in Godot 4.4.1. See game/README.txt for controls. Run the headless tests from game with `godot --headless -s camera_test.gd` and `godot --headless -s test.gd`. Publish each stable version as vX.Y.Z with Ridgeline-3D-X.Y.Z-Linux.zip in the matching version folder on the downloads branch so the updater can find it.
