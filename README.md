# Multi-Tenant Dev Sandbox

A Docker-based development sandbox with per-project user isolation, Nix-managed dependencies, and Happy Coder integration for remote AI-assisted coding.

## Quick Start

1. `cp config/projects.example.yaml projects.yaml` and edit
2. Add volume mounts to `docker-compose.yaml` for your projects and SSH pubkeys
3. `docker compose up -d`
4. `./scripts/hcdc start <project-name> --tool claude`

## Per-Project Setup

Each project repo needs two files at its root for automatic dependency activation:

**`.envrc`:**
```bash
use flake
```

**`flake.nix`** (example for a TypeScript project):
```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { nixpkgs, ... }:
    let
      pkgs = import nixpkgs { system = "x86_64-linux"; };
    in {
      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = with pkgs; [ nodejs bun typescript ];
      };
    };
}
```

When `cd`-ing into the project directory, direnv detects `.envrc`, runs `use flake`, and the project's nix dependencies are automatically available. No manual `nix develop` needed.
