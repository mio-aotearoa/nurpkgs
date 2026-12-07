{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  git,
  cmake,
  openssl,
  apple-sdk,
  zstd,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "misterdownloadmanager";
  version = "0.5.2-unstable-2026-12-06";

  src = fetchFromGitHub {
    owner = "anefzaoui";
    repo = "misterdownloadmanager";
    rev = "7e334ad1199f3b40ee6396961c5c7c9793a47c0e";
    hash = "sha256-6vNbU7CZOs83hb+DVgznk5I3lBqPYmnTtTtoTQ79F4U=";
  };

  cargoLock = {
    lockFile = "${finalAttrs.src}/Cargo.lock";
    outputHashes = {
      "craft-atomic-0.1.0" = "sha256-5+3SXAbiqbl0iS0QR+Fv/Cmpz8/pcGfwZqXTTlHNgTE=";
      "ecolor-0.37.0" = "sha256-kogkDahNnNEUxQIUYGTRpPjQoM14JyR4rYBCS+jpTE0=";
      "librqbit-9.1.0" = "sha256-gvR3rhQ3qUXA9IQW2W0F7RdFKIYOvKbPT/puxbFvNsM=";
      "librqbit-utp-0.7.0" = "sha256-hIYHHQTanM5RpFI+xjQ9nnKLK1pliIf9cVUAQGM+VAU=";
      "naga-30.0.1" = "sha256-Xgrwfu4BxtDtOz0IpmMThX/Uiiq4cGiOciRrNpYKWGg=";
      "windows-link-0.2.1" = "sha256-vljURt8SiqTvfOJYMgr9zWSBfNAcmFLHP1YNmFYBti4=";
      "winit-0.30.13" = "sha256-+67bk7cqhM5VHqROL3PeghmhKJvlPIxhU73ay45vaxw=";
    };
    allowBuiltinFetchGit = true;
  };

  cargoBuildFlags = [
    "-p"
    "mdm-app"
  ];
  cargoInstallFlags = [
    "-p"
    "mdm-app"
  ];

  nativeBuildInputs = [
    pkg-config
    git
    cmake
  ];

  preBuild = "unset AWS_LC_SYS_USE_SYSTEM";
  doCheck = false;
  buildInputs = [
    openssl
    apple-sdk
    zstd
  ];

  meta = {
    description = "Desktop download manager";
    homepage = "https://github.com/anefzaoui/misterdownloadmanager";
    license = lib.licenses.gpl3Plus;
    mainProgram = "misterdownloadmanager";
    platforms = lib.platforms.darwin;
  };
})
