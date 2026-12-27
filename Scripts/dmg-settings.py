# Read by dmgbuild; see Scripts/build-dmg.sh.
format = "ULFO"
files = ["dist/MotionWall.app"]
symlinks = {"Applications": "/Applications"}
hide_extensions = ["MotionWall.app"]
icon = "Assets/AppIcon.icns"
background = "Assets/dmg/background.png"  # background@2x.png is picked up as well.
window_rect = ((200, 200), (640, 428))  # The picture is 400 high; the rest is the title bar.
icon_size = 120
text_size = 14
icon_locations = {"MotionWall.app": (170, 180), "Applications": (470, 180)}
