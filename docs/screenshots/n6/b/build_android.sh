#!/bin/bash
# Inkarus N6 Strang B: kleines Android-Template (arm64, release). Im Godot-Quellordner ausführen.
# Umgebung: PROFILE (Pfad zum .gdbuild), SWAPPY=yes erst nach install_swappy_android.py, JOBS.
set -e
cd /c/dev/godot-4.6.1-src
export ANDROID_HOME="C:/Users/07080/AppData/Local/Android/Sdk"
ARCH=${1:-arm64}
python -m SCons platform=android target=template_release arch=$ARCH \
  production=yes disable_3d=yes optimize=size lto=full debug_symbols=no \
  build_profile=${PROFILE:-C:/dev/Inkarus/tools/template/build_profile.gdbuild} \
  module_bmp_enabled=no module_camera_enabled=no module_csg_enabled=no module_dds_enabled=no \
  module_enet_enabled=no module_fbx_enabled=no module_gltf_enabled=no module_gridmap_enabled=no \
  module_hdr_enabled=no module_interactive_music_enabled=no module_jsonrpc_enabled=no \
  module_ktx_enabled=no module_lightmapper_rd_enabled=no module_mobile_vr_enabled=no \
  module_mp3_enabled=no module_multiplayer_enabled=no module_navigation_2d_enabled=no \
  module_navigation_3d_enabled=no module_objectdb_profiler_enabled=no module_raycast_enabled=no \
  module_tga_enabled=no module_tinyexr_enabled=no module_upnp_enabled=no module_vhacd_enabled=no \
  module_webrtc_enabled=no module_websocket_enabled=no module_webxr_enabled=no \
  module_xatlas_unwrap_enabled=no module_zip_enabled=no module_meshoptimizer_enabled=no \
  module_cvtt_enabled=no module_betsy_enabled=no \
  swappy=${SWAPPY:-no} -j${JOBS:-16}
