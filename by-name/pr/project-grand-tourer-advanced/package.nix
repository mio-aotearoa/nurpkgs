{
  lib,
  clangStdenv,
  fetchgit,
  cmake,
  ninja,
  pkg-config,
  python3,
  SDL2,
  glslang,
  spirv-cross,
  vulkan-headers,
  vulkan-loader,
  makeWrapper,
  ps3dec,
  rpcs3,
  requireFileT,
  p7zip,
  generatedGameData ? null,
}:

let
  version = "0.1.0-unstable-2026-12-14";
  src = fetchgit {
    url = "https://github.com/PrimeTimerer/Project-Grand-Tourer-Advanced.git";
    tag = "v20261214-1244";
    fetchSubmodules = true;
    hash = "sha256-3qpjoy2lu59mtqWqiwiTN9X/ONgep5yE95cEzkA+Mxs=";
  };

  # GT6 disc ISO (Europe, BCES01893). Taken by default; the full recompilation
  # pipeline runs during the build.
  gt6Iso = requireFileT {
    id = "4FB0A20D13220A02369CB5218074539F3D310A10";
    hash = "sha256-2BKYTt/WyT9RR0h94LyxH1lwnb7Qz4JCeh6He70Jj7g=";
  };

  # Python with ps3recomp tool dependencies for the lift pipeline.
  python = python3.withPackages (ps: [
    ps.pycryptodome
    ps.capstone
    ps.construct
    ps.tabulate
    ps.tqdm
  ]);
in
clangStdenv.mkDerivation {
  pname = "project-grand-tourer-advanced";
  inherit version src;

  # Upstream's source tree is the Windows/D3D12 port. linux-port.patch wires the
  # host runner and the build to ps3recomp's Vulkan RSX backend instead; see the
  # patch header for the list of changes.
  patches = [ ./linux-port.patch ];

  postPatch = ''
    # patches/*.patch in the release were generated on a Windows checkout
    # (CRLF). Normalise each patch and the files it touches to LF first, or
    # GNU patch rejects the hunks on a POSIX tree.
    applyGt6Patch() {
      sed 's/\r$//' "$1" > "$TMPDIR/gt6.patch"
      sed -n 's|^+++ b/||p' "$TMPDIR/gt6.patch" | sort -u | while read -r f; do
        if [ -f "ps3recomp/$f" ]; then
          sed -i 's/\r$//' "ps3recomp/$f"
        fi
      done
      patch -d ps3recomp -p1 --forward --silent < "$TMPDIR/gt6.patch"
    }
    for patchFile in patches/*.patch; do
      applyGt6Patch "$patchFile"
    done
    patch -d ps3recomp -p1 --forward --silent \
      < ${./ps3recomp-linux-live-draw-stubs.patch}

    ${lib.optionalString (generatedGameData != null) ''
      # Use pre-lifted game data provided by the caller.
      cp -a ${generatedGameData}/recompiled/. recompiled/
      cp -a ${generatedGameData}/prx_src/. prx_src/
    ''}

    ${lib.optionalString (generatedGameData == null) ''
      echo "=== GT6 full pipeline from disc ISO ==="

      # 1. Decrypt the disc ISO with ps3dec (disc key for BCES01893 Europe).
      echo "--- Step 1: Decrypt disc ISO ---"
      mkdir -p "$TMPDIR/decrypted"
      ISO_FILE=$(ls ${gt6Iso}/*.iso | head -1)
      ${lib.getExe ps3dec} "$ISO_FILE" --dk F06F68C49FE3A3245FC2316138F8E523 \
        -o "$TMPDIR/decrypted" -s || {
        echo "ps3dec failed" >&2
        exit 1
      }
      DECRYPTED_ISO=$(ls "$TMPDIR/decrypted/"*_decrypted.iso | head -1)
      echo "Decrypted ISO: $DECRYPTED_ISO"

      # 2. Extract EMAIN.SELF from the decrypted ISO.
      echo "--- Step 2: Extract EMAIN.SELF ---"
      mkdir -p "$TMPDIR/gamedata/PS3_GAME/USRDIR"
      ${lib.getExe p7zip} x "$DECRYPTED_ISO" \
        "PS3_GAME/USRDIR/EMAIN.SELF" -o"$TMPDIR/gamedata" || {
        echo "7z extraction failed" >&2
        exit 1
      }
      if [ ! -f "$TMPDIR/gamedata/PS3_GAME/USRDIR/EMAIN.SELF" ]; then
        echo "EMAIN.SELF not found after extraction" >&2
        exit 1
      fi

      # Verify the SELF has a valid SCE header (magic 0x53434500). If the disc
      # key is wrong, the decrypted sectors are garbage and the SELF header
      # will be missing, so fail early with a clear message.
      MAGIC=$(dd if="$TMPDIR/gamedata/PS3_GAME/USRDIR/EMAIN.SELF" bs=1 count=4 2>/dev/null | od -An -tx1 | tr -d ' ')
      if [ "$MAGIC" != "53434500" ]; then
        echo "EMAIN.SELF has no valid SCE header (got: $MAGIC)." >&2
        echo "The disc key does not work for this ISO pressing." >&2
        echo "This nix-store ISO (MD5 b90f58e24f72e460d8c543623cb9247a) differs" >&2
        echo "from the redump (MD5 5e871429fa7284de1131d039616d74bb)." >&2
        echo "Provide a redump-matching ISO or use generatedGameData." >&2
        exit 1
      fi

      # 3. Decrypt EMAIN.SELF -> EMAIN.ELF with RPCS3's CLI.
      # RPCS3 carries the SELF decryption keys; no firmware is needed for
      # APP-type SELFs (it prints "Missing Firmware" and still decrypts).
      echo "--- Step 3: Decrypt EMAIN.SELF with RPCS3 ---"
      export HOME="$TMPDIR/rpcs3home"
      mkdir -p "$HOME"
      echo "" | ${lib.getExe rpcs3} --decrypt \
        "$TMPDIR/gamedata/PS3_GAME/USRDIR/EMAIN.SELF" || true
      if [ ! -f "$TMPDIR/gamedata/PS3_GAME/USRDIR/EMAIN.ELF" ]; then
        echo "RPCS3 SELF decryption failed: EMAIN.ELF not produced" >&2
        exit 1
      fi
      mkdir -p game
      cp "$TMPDIR/gamedata/PS3_GAME/USRDIR/EMAIN.ELF" game/EMAIN.ELF
      echo "EMAIN.ELF ready: $(wc -c < game/EMAIN.ELF) bytes"

      # 4. Lift the game's PPU code.
      echo "--- Step 4: Lift game PPU code ---"
      mkdir -p out recompiled
      ${python}/bin/python3 ps3recomp/tools/ppu_loader.py game/EMAIN.ELF -o out/ || {
        echo "ppu_loader failed" >&2
        exit 1
      }
      ${python}/bin/python3 ps3recomp/tools/ppu_lifter.py game/EMAIN.ELF \
        --functions out/EMAIN.functions.json \
        --hle-stubs out/EMAIN.imports.json \
        --insn-patches out/EMAIN.insn_patches.json \
        --output recompiled/ \
        --chunk-lines 100000 \
        --code-end 0x10C2208 || {
        echo "ppu_lifter failed" >&2
        exit 1
      }
      ${python}/bin/python3 tools/post_lift.py recompiled || {
        echo "post_lift failed" >&2
        exit 1
      }
      ${python}/bin/python3 tools/trainer_post_lift.py recompiled \
        --bindings tools/native_bindings.json || {
        echo "trainer_post_lift failed" >&2
        exit 1
      }
      ${python}/bin/python3 tools/optimize_pdi_leaf.py || true
      ${python}/bin/python3 tools/optimize_pdi_leaves.py || true

      echo "=== Pipeline complete ==="
    ''}
  '';

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    python
    makeWrapper
    ps3dec
    rpcs3
    p7zip
  ];
  buildInputs = [
    SDL2
    glslang
    spirv-cross
    vulkan-headers
    vulkan-loader
  ];

  cmakeFlags = [
    "-DPS3RECOMP_RSX_VULKAN=ON"
    "-DPS3RECOMP_VULKAN_INCLUDE_DIR=${lib.getDev vulkan-headers}/include"
    "-DCMAKE_BUILD_TYPE=Release"
  ];

  postInstall = ''
    wrapProgram "$out/bin/GT6Recomp" \
      --prefix LD_LIBRARY_PATH : ${
        lib.makeLibraryPath [
          vulkan-loader
          SDL2
        ]
      }
  '';

  meta = {
    description = "WIP Linux Vulkan build of Project Grand Tourer Advanced (GT6 static recompilation)";
    homepage = "https://github.com/PrimeTimerer/Project-Grand-Tourer-Advanced";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "GT6Recomp";
  };
}
