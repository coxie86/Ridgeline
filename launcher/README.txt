Ridgeline Launcher 1.1 | Windows and Linux x86-64

Downloads updates directly over HTTPS. No GitHub account or additional software required.

Linux Mint
Extract the Linux ZIP. Open a terminal in the extracted folder.
Run sh install.sh
The installer adds Ridgeline to Games and starts it. Use that menu entry from now on.
If you previously enabled the hourly download service, you can stop duplicate ZIP downloads with
systemctl --user disable --now ridgeline-download.timer

Windows 10/11
Extract the ZIP and double-click RidgelineLauncher.exe each time you play.
You can create a desktop shortcut to the EXE. The executable is unsigned.

Every launch checks for the latest stable game release. First launch downloads a dedicated copy even if you already have a manual install. After that, only a newer version downloads. If the update check or download fails, the installed game starts. Internet is required for first launch.
Old builds remain under %LOCALAPPDATA%\Ridgeline\versions on Windows or ~/.local/share/Ridgeline/versions on Linux by default. You may delete older version folders when the game is closed. User settings remain in Godot's user data folder.
The launcher updates the game only. Launcher upgrades are manual.
