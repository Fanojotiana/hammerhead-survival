# TexturePacker Configuration for Hammerhead Survival
# Save as: assets/images/atlas.tps
# Run: TexturePacker --sheet assets/images/atlas_game.png --data assets/images/atlas_game.json --format json-array --opt RGBA8888 --scale 1.0 --size-constraints POT --trim-mode None assets/images/player assets/images/creatures assets/images/background assets/images/ui

# Required sprites (create as individual PNGs first, then pack):
# 
# PLAYER (80x80 each):
# - player/hammerhead.png
# - player/hammerhead_shadow.png
#
# CREATURES:
# - creatures/fish_sardine.png (32x32)
# - creatures/fish_mackerel.png (48x48)
# - creatures/fish_tuna.png (72x72)
# - creatures/fish_golden.png (64x64)
# - creatures/predator_shark.png (120x120)
# - creatures/predator_orca.png (140x140)
# - creatures/predator_jellyfish.png (80x80)
# - creatures/trap_net.png (100x100)
#
# BACKGROUND (power-of-2 tiles for Parallax):
# - background/ocean_deep_512.png (512x512)
# - background/ocean_mid_512.png (512x512)
# - background/ocean_surface_512.png (512x512)
# - background/caustics_512.png (512x512)
#
# UI:
# - ui/joystick_base.png (120x120)
# - ui/joystick_knob.png (48x48)
# - ui/button_mordre.png (68x68)
# - ui/button_sprint.png (64x64)
# - ui/pause_icon.png (28x28)
# - ui/stat_heart.png (16x16)
# - ui/stat_fish.png (16x16)
# - ui/stat_bolt.png (16x16)
# - ui/icon_play.png (24x24)
# - ui/icon_settings.png (24x24)
# - ui/icon_info.png (24x24)
# - ui/icon_replay.png (24x24)
# - ui/icon_home.png (24x24)
# - ui/icon_star.png (20x20)
# - ui/icon_timer.png (20x20)
# - ui/icon_trophy.png (24x24)
# - ui/icon_new_record.png (20x20)

# Output:
# - assets/images/atlas_game.png (2048x2048 or 4096x4096)
# - assets/images/atlas_game.json (TexturePacker JSON Array format)