{
  description = "DiskDigger - recover deleted files from disk";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      srcBySystem = {
        x86_64-linux = {
          url = "https://diskdigger.org/diskdigger_linux_x64.zip";
          hash = "sha256-h5Dcvrz1AHhtiiMTLXknwjAhHqhMryG9F65Po3vOAgc=";
        };
        aarch64-linux = {
          url = "https://diskdigger.org/diskdigger_linux_arm64.zip";
          hash = "sha256-IwIdI2KtYJu8RB3x2pqoEgN+Wc8DE6yEumLFqd9Cs1M=";
        };
      };
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
          src = srcBySystem.${system};

          # Installed unmodified — patchelf corrupts .NET single-file bundles,
          # and ld.so invocation tricks confuse /proc/self/exe which .NET uses
          # to locate the embedded bundle.
          diskdigger-unwrapped = pkgs.stdenv.mkDerivation {
            pname = "diskdigger-unwrapped";
            version = "unstable-2026-05-09";

            src = pkgs.fetchurl {
              inherit (src) url hash;
            };

            nativeBuildInputs = [ pkgs.unzip ];
            dontBuild = true;
            dontFixup = true;

            unpackPhase = "unzip $src";

            installPhase = ''
              install -Dm755 diskdigger $out/bin/diskdigger
            '';
          };

          # buildFHSEnv creates a FHS-compatible chroot via bubblewrap so the
          # binary can use the system dynamic linker path (/lib64/ld-linux-*.so.2)
          # without any ELF patching, and /proc/self/exe resolves correctly.
          diskdigger = pkgs.buildFHSEnv {
            name = "diskdigger";

            targetPkgs = p: [
              p.zlib
              p.stdenv.cc.cc.lib  # libgcc_s, libstdc++
              p.icu               # libicui18n, libicuuc — required by .NET globalization
              p.openssl           # libssl, libcrypto
              p.fontconfig        # libfontconfig — required by bundled libSkiaSharp
              # X11 + input — required by Avalonia on X11
              p.libx11
              p.libxext
              p.libxi
              p.libxcursor
              p.libxrandr
              p.libxrender
              p.libxtst
              p.libxcb
              p.libice            # libICE — X11 ICE protocol (Avalonia session management)
              p.libsm             # libSM — X11 session management
              p.dbus              # libdbus-1 — Avalonia desktop integration
            ];

            runScript = "${diskdigger-unwrapped}/bin/diskdigger";

            meta = with pkgs.lib; {
              description = "File recovery tool that scans disks for deleted files";
              homepage = "https://diskdigger.org";
              license = licenses.unfree;
              platforms = [ "x86_64-linux" "aarch64-linux" ];
              mainProgram = "diskdigger";
            };
          };
        in
        {
          inherit diskdigger;
          default = diskdigger;
        }
      );
    };
}
