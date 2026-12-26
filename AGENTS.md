# Ridgeline game releases

Each completed gameplay change or batch requested together gets its own incremental release. Increment the patch number from the latest published stable version unless a new milestone was requested. Never reuse a published version for a changed build.

* Set application/config/version in game/project.godot. Menus, HUD and diagnostic logs read it directly. Update the game text files and README.
* Run regression tests and package the same game revision for Windows and Linux.
* Preserve previous builds. Publish both archives on the downloads branch under vX.Y.Z/Ridgeline-3D-X.Y.Z-{Linux,Windows}.zip and verify their GitHub blob IDs before making the matching source tag the latest stable release.
* Verify the launcher update from the previous version. Report any untested platform or publication blocker clearly.
