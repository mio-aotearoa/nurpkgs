{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
  pkg-config,
  makeWrapper,
  stdenv,
  apple-sdk_14,
  libxkbcommon,
  wayland,
  libGL,
  vulkan-loader,
  gtk3,
  alsa-lib,
  libudev-zero,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "kanso-companionapp";
  version = "0.2.3";

  # The companion workspace embeds files from the repository root
  # (registry/packages.json, assets/fonts, assets/cover_catalog.json), so the
  # whole tree is the source and the build happens in companion/.
  src = fetchFromGitHub {
    owner = "v0lumehi";
    repo = "kanso";
    tag = "v${finalAttrs.version}";
    hash = "sha256-MLUbOIpjUmz8ZesiuVme3kmbWTeTN25+J+ujCN7zvyk=";
  };

  cargoRoot = "companion";
  buildAndTestSubdir = finalAttrs.cargoRoot;

  cargoLock = {
    lockFile = "${finalAttrs.src}/companion/Cargo.lock";
    outputHashes = {
      "accesskit_atspi_common-0.21.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "accesskit_macos-0.27.2" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "accesskit_unix-0.24.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "accesskit_windows-0.35.2" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "naga-30.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "parley_engine-0.12.0" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-core-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-edit-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-gpu-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-highlights-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-image-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-justify-0.1.0" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-kit-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-media-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-motion-0.1.0" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-spell-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-staging-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-taffy-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-text-0.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "rune-tiny-skia-path-0.11.4" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "sctk-adwaita-0.10.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "wgpu-hal-30.0.1" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
      "winit-0.30.13" = "sha256-QEcLR1zshSyzQsfmvCVsVZ0aflvb51MdnjzBU0CXXpk=";
    };
  };

  cargoBuildFlags = [
    "-p"
    "kanso-companion"
  ];

  nativeBuildInputs = [ pkg-config ];

  buildInputs =
    lib.optionals stdenv.hostPlatform.isDarwin [ apple-sdk_14 ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      libxkbcommon
      wayland
      libGL
      vulkan-loader
      gtk3
      alsa-lib
      libudev-zero
      libx11
      libxcursor
      libxi
      libxrandr
    ];

  postPatch = ''
    # rune-text's fonts module reads Inter fonts from a sibling `rune` crate via a
    # relative path (../../../rune/assets/...). Nix's cargo vendor flattens each
    # crate into its own versioned directory, so reconstruct that relative layout.
    mkdir -p "$cargoDepsCopy/rune/assets"
    cp "$cargoDepsCopy"/rune-0.0.1/crates/rune/assets/Inter-*.ttf "$cargoDepsCopy/rune/assets/"
  '';

  # The upstream suite needs a live Switch over USB MTP; only the unit tests
  # that run without hardware are meaningful here.
  doCheck = false;

  postFixup = lib.optionalString stdenv.hostPlatform.isLinux ''
    patchelf $out/bin/kanso-companion --add-rpath ${lib.makeLibraryPath [
      libGL
      vulkan-loader
      wayland
      libxkbcommon
    ]}
  '';

  passthru.updateScript = nix-update-script { };

  meta = with lib; {
    description = "Kanso Companion - desktop installer and SD/USB transfer tool for the Kanso Switch 2 launcher";
    homepage = "https://github.com/v0lumehi/kanso";
    downloadPage = "https://github.com/v0lumehi/kanso/releases";
    license = licenses.mit;
    mainProgram = "kanso-companion";
    platforms = platforms.unix;
  };
})
