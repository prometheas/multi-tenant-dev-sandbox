{
  description = "Multi-tenant dev sandbox — global packages";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg:
          builtins.elem (nixpkgs.lib.getName pkg) [
            "claude-code"
          ];
      };
    in
    {
      packages.${system}.default = pkgs.buildEnv {
        name = "sandbox-global-packages";
        paths = with pkgs; [
          # Core tools
          git
          curl
          jq
          yq-go            # for parsing projects.yaml in shell scripts
          openssh

          # Nix ecosystem
          direnv
          nix-direnv

          # AI coding tools
          claude-code

          # JS/TS runtime (needed for happy-coder and codex)
          nodejs

          # Dev essentials
          gh
          bun
        ];
      };

      devShells.${system}.default = pkgs.mkShell {
        packages = self.packages.${system}.default.paths;
      };
    };
}
