# Multi-Tenant Dev Sandbox

A Docker-based development sandbox with per-project user isolation, Nix-managed dependencies, and Happy Coder integration for remote AI-assisted coding.

## Quick Start

1. `cp config/projects.example.yaml projects.yaml` and edit
2. `docker compose up -d`
3. `./scripts/hcdc start <project-name> --tool claude`
