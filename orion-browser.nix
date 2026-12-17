{
  lib,
  stdenv,
  fetchFromGitHub,
  version,
  tag,
  hash,
  cmake,
  ninja,
  pkg-config,
  go,
  blueprint-compiler,
  gobject-introspection,
  wrapGAppsHook4,
  copyDesktopItems,
  makeDesktopItem,
  glib,
  glib-networking,
  gtk4,
  libadwaita,
  webkitgtk_6_0,
  libsecret,
  libsoup_3,
  libsysprof-capture,
  fontconfig,
  pango,
  curl,
  openssl,
  sqlite,
  zlib,
  libuv,
  libzip,
  pugixml,
  reflect-cpp,
  gst_all_1,
  adwaita-icon-theme,
  hicolor-icon-theme,
}:

let
  appId = "com.kagi.Orion.native";
in
stdenv.mkDerivation (finalAttrs: {
  pname = "orion-browser";
  inherit version;

  src = fetchFromGitHub {
    owner = "DoublOne-Studios";
    repo = "orion-linux";
    inherit tag hash;
  };

  strictDeps = true;

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    go
    blueprint-compiler
    gobject-introspection
    wrapGAppsHook4
    copyDesktopItems
  ];

  buildInputs = [
    glib
    glib-networking
    gtk4
    libadwaita
    webkitgtk_6_0
    libsecret
    libsoup_3
    libsysprof-capture
    fontconfig
    pango
    curl
    openssl
    sqlite
    zlib
    libuv
    libzip
    pugixml
    reflect-cpp
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-ugly
    gst_all_1.gst-libav
  ];

  postPatch = ''
    # Keep the native app ID used by existing profiles and keyring entries.
    cat > UserManifest.cmake <<'EOF'
    set(DEVELOPER_ID "com.kagi")
    EOF

    # Use system blueprint-compiler instead of vendored python script
    substituteInPlace app/CMakeLists.txt \
      --replace-fail \
        'python3 ''${PROJECT_SOURCE_DIR}/tools/blueprint-compiler/blueprint-compiler.py' \
        'blueprint-compiler'

    # Use system webkitgtk-6.0 when ORION_USE_SYSTEM_DEPS is enabled
    test -f app/src/core_module/cmake/gtk/WebKit.cmake
    cat > app/src/core_module/cmake/gtk/WebKit.cmake <<'EOF'
    include(GNUInstallDirs)
    add_library(WebKit STATIC ''${WEBKIT_SOURCE_DIR}/../../cmake/dummy.cpp)
    install(TARGETS WebKit EXPORT orion_coreConfig
        RUNTIME DESTINATION bin
        LIBRARY DESTINATION lib
        ARCHIVE DESTINATION lib
    )
    if(ENABLE_WEBKIT)
        pkg_check_modules(LIBSOUP REQUIRED IMPORTED_TARGET libsoup-3.0)
        pkg_check_modules(WEBKITGTK REQUIRED IMPORTED_TARGET webkitgtk-6.0)
        set(WebKit_FOUND 1)
        set_target_properties(WebKit PROPERTIES OUTPUT_NAME "_dummy_")
        target_link_libraries(WebKit PUBLIC
            $<BUILD_INTERFACE:PkgConfig::WEBKITGTK>
            $<BUILD_INTERFACE:PkgConfig::LIBSOUP>
        )
        target_compile_definitions(WebKit PUBLIC
            ENABLE_WEBKIT=1
        )
    endif()
    EOF

    # Use standard CMake FindSQLite3 instead of vcpkg's unofficial-sqlite3
    substituteInPlace app/src/core_module/CMakeLists.txt \
      --replace-fail 'find_package(unofficial-sqlite3 CONFIG REQUIRED)' 'find_package(SQLite3 REQUIRED)' \
      --replace-fail 'unofficial::sqlite3::sqlite3' 'SQLite::SQLite3'

    # Use standard CMake FindZLIB and pkg-config libuv when using system deps
    substituteInPlace app/src/core_module/common/CMakeLists.txt \
      --replace-fail 'find_package(ZLIB CONFIG REQUIRED COMPONENTS static)' 'find_package(ZLIB REQUIRED)' \
      --replace-fail 'find_package(libuv CONFIG REQUIRED)' \
        'find_package(PkgConfig REQUIRED)
    pkg_check_modules(LIBUV REQUIRED IMPORTED_TARGET libuv)
    if(NOT TARGET libuv::uv)
      add_library(libuv::uv INTERFACE IMPORTED)
      target_link_libraries(libuv::uv INTERFACE PkgConfig::LIBUV)
    endif()'
  '';

  preConfigure = ''
    export HOME="$TMPDIR"
    export GOCACHE="$TMPDIR/go-cache"
    export GOPATH="$TMPDIR/go"
    export CGO_ENABLED=0
    export GOPROXY=off
    export GOTOOLCHAIN=local
  '';

  cmakeFlags = [
    (lib.cmakeBool "ENABLE_WEBKIT" true)
    (lib.cmakeBool "ORION_USE_SYSTEM_DEPS" true)
    (lib.cmakeBool "ORION_COMMON_USE_GLIB" true)
    (lib.cmakeBool "ORION_NET_USE_CURL" true)
    (lib.cmakeBool "ORION_NET_USE_SOUP" false)
    (lib.cmakeFeature "GO_EXECUTABLE" (lib.getExe go))
  ];

  desktopItems = [
    (makeDesktopItem {
      name = appId;
      desktopName = "Orion Browser";
      comment = "Orion Web Browser";
      exec = "orion-browser %U";
      icon = appId;
      terminal = false;
      categories = [
        "Network"
        "WebBrowser"
      ];
      keywords = [
        "Internet"
        "WWW"
        "Browser"
        "Web"
      ];
      mimeTypes = [
        "text/html"
        "text/xml"
        "application/xhtml+xml"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
        "x-scheme-handler/about"
        "x-scheme-handler/unknown"
      ];
      startupWMClass = appId;
    })
  ];

  postInstall = ''
    rm -f "$out/bin/app.gdbserver.sh"
    rm -rf "$out/include" "$out/lib/cmake" "$out/lib/lib_dummy_.a"
    [ ! -d "$out/lib" ] || rmdir --ignore-fail-on-non-empty "$out/lib"
    ln -s oriongtk "$out/bin/orion-browser"

    # Install icons
    for size in 16 32 64 128 256; do
      install -Dm644 "$src/cmake/app_icon_''${size}.png" \
        "$out/share/icons/hicolor/''${size}x''${size}/apps/${appId}.png"
    done

    # gobject-introspection is only needed at build time for blueprint-compiler;
    # clear GI_TYPELIB_PATH before preFixupPhases so wrapGAppsHook4 doesn't pull it into the runtime closure.
    unset GI_TYPELIB_PATH
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --suffix XDG_DATA_DIRS : "${adwaita-icon-theme}/share:${hicolor-icon-theme}/share"
    )
  '';

  meta = {
    description = "Orion Web Browser for Linux built from source (DoublOne-Studios fork)";
    homepage = "https://github.com/DoublOne-Studios/orion-linux";
    changelog = "https://github.com/DoublOne-Studios/orion-linux/releases/tag/${tag}";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.fromSource ];
    mainProgram = "orion-browser";
    platforms = lib.platforms.linux;
  };
})
