{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pugixml,
  version,
  hash,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "reflect-cpp";
  inherit version;

  src = fetchFromGitHub {
    owner = "getml";
    repo = "reflect-cpp";
    tag = "v${finalAttrs.version}";
    inherit hash;
  };

  strictDeps = true;

  nativeBuildInputs = [
    cmake
    ninja
  ];

  propagatedBuildInputs = [
    pugixml
  ];

  cmakeFlags = [
    (lib.cmakeBool "REFLECTCPP_USE_VCPKG" false)
    (lib.cmakeBool "REFLECTCPP_USE_BUNDLED_DEPENDENCIES" true)
    (lib.cmakeBool "REFLECTCPP_JSON" true)
    (lib.cmakeBool "REFLECTCPP_UBJSON" false)
    (lib.cmakeBool "REFLECTCPP_XML" true)
    (lib.cmakeBool "REFLECTCPP_INSTALL" true)
    (lib.cmakeBool "CMAKE_POSITION_INDEPENDENT_CODE" true)
    (lib.cmakeFeature "CMAKE_CXX_STANDARD" "20")
  ];

  meta = {
    description = "C++-20 library for fast serialization, deserialization and validation using reflection";
    homepage = "https://github.com/getml/reflect-cpp";
    changelog = "https://github.com/getml/reflect-cpp/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.fromSource ];
    platforms = lib.platforms.linux;
  };
})
