# Cuprim app icon

The editable Apple Icon Composer document lives at
`Sources/Cuprim/Resources/AppIcon/AppIcon.icon`. Its two vector layers,
`Cup.svg` and `Rim.svg`, share an unmasked 1024-point canvas. Icon Composer
applies the background gradient, glass, highlights and system mask.

1. Run `./script/open_icon_composer.sh` and save edits in the existing document.
2. Run `./script/build_app_icon.sh` to export the default and dark previews,
   About image and Finder fallback.
3. Run `CONFIG=debug LAUNCH=0 ./script/package_app.sh` to compile the native
   appearance variants into the app’s `Assets.car` and build its `AppIcon.icns`.

The monochrome status gauge is separate. The older flat layers in this
directory are design references. The website and menu-bar generator
`script/generate_icons.py` is unnecessary for app icon changes.
