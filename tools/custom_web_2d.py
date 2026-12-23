# Ultra-lean 2D-only Godot 4.8 Web (Single-Threaded) release template profile for Warrior Rush.
# Strips 3D, Physics2D/3D, Navigation2D/3D, XR, ICU/HarfBuzz (text_server_adv), and ~45 unused modules.
# Keeps: GDScript, FreeType, TextServerFallback (renders CJK + Latin), WebP, OGG/Vorbis, OpenGL/WebGL2.

target = "template_release"
platform = "web"
threads = "no"
debug_symbols = "no"
optimize = "size_extra"
lto = "thin"
deprecated = "no"
minizip = "no"

disable_3d = "yes"
disable_physics_2d = "yes"
disable_physics_3d = "yes"
disable_navigation_2d = "yes"
disable_navigation_3d = "yes"
disable_xr = "yes"

modules_enabled_by_default = "no"
module_gdscript_enabled = "yes"
module_freetype_enabled = "yes"
module_text_server_fb_enabled = "yes"
module_webp_enabled = "yes"
module_ogg_enabled = "yes"
module_vorbis_enabled = "yes"
