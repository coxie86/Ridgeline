Ridgeline Launcher 1.0 | Windows and Linux x86-64

This private game requires GitHub CLI (https://cli.github.com/) signed into an account with access to coxie86/Ridgeline. The launcher uses your existing GitHub CLI login.

Linux Mint
Extract the Linux ZIP. Open a terminal in the extracted folder.
If needed, install GitHub CLI with sudo apt install gh
Run sh install.sh
The installer adds Ridgeline to Games and starts it. Use that menu entry from now on.
If you previously enabled the hourly download service, you can stop duplicate ZIP downloads with
systemctl --user disable --now ridgeline-download.timer

Windows 10/11
Install GitHub CLI from https://cli.github.com/ and open a new PowerShell window.
Run gh auth login and sign in to GitHub.com with your browser.
Extract the ZIP and double-click RidgelineLauncher.exe each time you play.
You can create a desktop shortcut to the EXE. The executable is unsigned.

Every launch checks for the latest stable game release. First launch downloads a dedicated copy even if you already have a manual install. After that, only a newer version downloads. If the update check or download fails, the installed game starts. Internet is required for first launch.
Old builds remain under %LOCALAPPDATA%\Ridgeline\versions on Windows or ~/.local/share/Ridgeline/versions on Linux by default. You may delete older version folders when the game is closed. User settings remain in Godot's user data folder.
The launcher updates the game only. Launcher upgrades are manual.
