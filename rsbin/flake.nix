{
  inputs = {
    pkgs.url = "github:NixOS/nixpkgs/4fe25e12eb9f4c744966dd3de5a05246cf098601"; # 26-11-6
    rust-overlay = {
      url = "github:oxalica/rust-overlay/74cebce67ef6671ea48fda353a5be2d229bd2920"; # 26-11-6
      inputs.nixpkgs.follows = "pkgs";
    };
  };

  outputs = inputs:
    let
      system = "x86_64-linux";

      pkgs = import inputs.pkgs {
        inherit system;
        overlays = [ (import inputs.rust-overlay) ];
      };

      rust-toolchain = channel: version:
        pkgs.rust-bin."${channel}"."${version}".complete.override {
          extensions = [ "rust-src" ];
        };

      build-pkg = src: bin-name: bin-rename: pkgs.rustPlatform.buildRustPackage {
        inherit src;

        name = bin-name;

        nativeBuildInputs = [
          (rust-toolchain "stable" "1.98.1")
        ];

        cargoLock = {
          lockFile = "${src}/Cargo.lock";
          allowBuiltinFetchGit = true;
        };

        buildPhase = ''
          cargo b -r --offline
        '';

        doCheck = false;

        installPhase = ''
          mkdir -p $out/bin
          cp target/release/${bin-name} $out/bin/${bin-rename}
        '';
      };
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        name = "rsbin";

        # Use nightly fmt for better style
        RUSTFMT = "${rust-toolchain "nightly" "2026-09-16"}/bin/rustfmt";

        nativeBuildInputs = [
          (rust-toolchain "stable" "1.98.1")
        ];
      };

      packages.${system} = {
        edit-config = build-pkg ./edit-config "edit-config";
        dup-img-finder = build-pkg
          (pkgs.fetchFromGitHub {
            owner = "Thaumy";
            repo = "dup-img-finder";
            rev = "43c4bcff7a8db923dd6cbd8aabf53b9f9d4fc51d";
            hash = "sha256-fSe8erxUdetVqIT7B6VgAnNTR8y0ZZWJ8Frzlny+ljE=";
          }) "dup-img-finder";
        git-abort = build-pkg ./git-abort "git-abort";
        git-blame-line = build-pkg ./git-blame-line "git-blame-line";
        git-conflicts = build-pkg ./git-conflicts "git-conflicts";
        git-continue = build-pkg ./git-continue "git-continue";
        git-modified = build-pkg ./git-modified "git-modified";
        safe-remove = build-pkg ./safe-remove "safe-remove";
        screenshot = build-pkg ./screenshot "screenshot";
        sh-history-filter = build-pkg
          (pkgs.fetchFromGitHub {
            owner = "Thaumy";
            repo = "sh-history-filter";
            rev = "v0.0.5";
            hash = "sha256-+r3S84KQEESPoSA86glyjZK/QSpoF2ujyQ1DwZaUNYw=";
          }) "sh-history-filter";
        sh-prompt = build-pkg ./sh-prompt "sh-prompt";
        sh-title = build-pkg ./sh-title "sh-title";
        vi-project = build-pkg ./vi-project "vi-project";
        vi-visual-pane = build-pkg ./vi-visual-pane "vi-visual-pane";
        wm-action = build-pkg ./wm-action "wm-action";
      };
    };
}
