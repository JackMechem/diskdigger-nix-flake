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
          pkgs = nixpkgs.legacyPackages.${system};
          src = srcBySystem.${system};

          diskdigger = pkgs.stdenv.mkDerivation {
            pname = "diskdigger";
            version = "unstable-2026-05-09";

            src = pkgs.fetchurl {
              inherit (src) url hash;
            };

            nativeBuildInputs = [
              pkgs.unzip
              pkgs.autoPatchelfHook
            ];

            buildInputs = [
              pkgs.stdenv.cc.cc.lib  # libgcc_s.so.1, libstdc++.so.6
              pkgs.zlib              # libz.so.1
            ];

            dontBuild = true;

            unpackPhase = ''
              unzip $src
            '';

            installPhase = ''
              install -Dm755 diskdigger $out/bin/diskdigger
            '';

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
