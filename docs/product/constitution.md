# Multi-Tenant Dev Sandbox Constitution

> The governing principles for this project. AI agents and human contributors must read and follow this constitution before any planning or implementation.

---

## Core Principles

### 1. Isolation by Default

Every project runs as a separate Unix user with mode 700 on its directory. No project user can read, write, or traverse another project's files. Isolation is enforced by the operating system, not by application-level checks. If a feature would weaken user-level isolation, it must not ship.

### 2. Simplicity Over Cleverness

The sandbox uses well-understood, battle-tested primitives: Unix users, file permissions, SSH, Docker, Nix flakes. No custom runtimes, no novel sandboxing frameworks, no abstraction layers that obscure what the system is doing. A developer should be able to `docker exec` into the container and understand the setup by reading `/etc/passwd` and `ls -la /projects/`.

### 3. Explicit Configuration

All behavior is driven by `projects.yaml`. No magic auto-discovery of projects, no convention-over-configuration for volume mounts. If a project isn't in the config, it doesn't exist in the container. If a volume isn't mounted in `docker-compose.yaml`, it isn't accessible. Explicit is better than implicit.

### 4. Nix for Reproducibility

Global tooling is defined in the container's `flake.nix`. Per-project dependencies are defined in each project's own `flake.nix` and activated via `direnv + nix-direnv`. No `apt install` in project setup. No version managers (`nvm`, `pyenv`). Nix is the single source of truth for all packages. Exception: npm packages not available in nixpkgs (e.g., `happy-coder`, `@openai/codex`) may be installed via `npm install -g` in the Dockerfile; migrate these to Nix when they become available.

### 5. Minimal Footprint

The container should be as small as practical. Debian slim base. No desktop environment, no GUI libraries, no services beyond sshd and nix-daemon. Every added package must justify its presence. The goal is a lean, fast-starting sandbox, not a general-purpose development VM.

---

## Tech Stack Constraints

### Allowed

| Layer | Technology | Version / Source |
|-------|-----------|-----------------|
| Base image | `debian:bookworm-slim` | Latest bookworm |
| Package manager | Nix (multi-user daemon, flakes) | nixpkgs-unstable |
| Container | Docker + Docker Compose | v2 compose spec |
| Shell | Bash | System default |
| Remote access | OpenSSH server | Debian package |
| Env management | direnv + nix-direnv | Via Nix |
| AI tools | Claude Code, Codex CLI, Happy Coder | Via Nix / npm |
| Config format | YAML (`projects.yaml`) | Parsed with yq-go |
| Scripts | Bash (POSIX-compatible where possible) | — |

### Forbidden

- **No Python scripts** for infrastructure — Bash + jq/yq only for container scripts
- **No Ansible/Terraform/Pulumi** — this is a single container, not infrastructure-as-code
- **No custom daemon processes** — only sshd and nix-daemon run as long-lived services
- **No web UI** — control is via CLI (`hcdc`) and Happy Coder iOS
- **No multi-arch in v1** — target `x86_64-linux` only; ARM/Darwin support is a future enhancement

---

## Code Quality Standards

### Shell Scripts

- All scripts use `set -euo pipefail`
- All scripts have a shebang: `#!/usr/bin/env bash`
- Variables are quoted: `"$VAR"` not `$VAR`
- Functions are used for logical grouping in scripts over 50 lines
- No inline `sed` surgery on config files — use `yq` for YAML, structured tools for structured data

### Dockerfile

- Each `RUN` layer has a comment explaining its purpose
- Layers are ordered for cache efficiency (least-changing first)
- `apt-get` calls include `--no-install-recommends` and clean up `/var/lib/apt/lists/*`
- `COPY` uses `--chown` where the file needs non-root ownership

### Nix

- Flakes only — no `shell.nix` / `default.nix` legacy patterns
- `nixpkgs-unstable` for all inputs unless a stable pin is required for compatibility
- Unfree packages are explicitly allowlisted by name in `config.allowUnfreePredicate`
- No `with pkgs;` at the top level — use `with pkgs;` only in `paths` or `packages` lists

### Configuration

- `projects.example.yaml` is committed; `projects.yaml` is gitignored
- Secrets (SSH private keys, API tokens) are never committed or copied into the image
- SSH public keys are mounted read-only at runtime, not baked into the image

---

## Security Principles

### Authentication

- SSH key-based authentication only; passwords are disabled
- Root login over SSH is disabled
- Each project user has its own authorized_keys derived from config

### Authorization

- Project directories: mode `700`, owned by `<project-user>:<project-group>`
- `/nix/store`: world-readable (immutable, safe to share)
- Global tools: available to all users via shared Nix profile
- The `admin` user has sudo but is not used for project work

### Secrets Management

- No secrets are baked into the Docker image
- SSH keys are bind-mounted at runtime
- API keys (Anthropic, OpenAI) are passed via environment variables at session time, not stored in the container

### Threat Model Scope

- **In scope:** File-system isolation between projects, SSH hardening, permission enforcement
- **Out of scope (v1):** Network isolation between project users, per-user resource limits (cgroups), per-user `/tmp` isolation

---

## Testing Strategy

### Manual Verification (v1)

End-to-end verification is manual and documented in the implementation plan (Task 13). Automated testing is a future enhancement.

| What | How |
|------|-----|
| Container builds | `docker compose build` succeeds |
| Users created | `id project-<name>` returns expected UID |
| Permissions enforced | Cross-project `ls` returns "Permission denied" |
| SSH access works | `ssh -p 2222 project-<name>@localhost` connects |
| direnv activates | `which node` resolves to Nix store path after cd |
| hcdc commands work | `hcdc list`, `hcdc status`, `hcdc shell <project>` |

### Future: Automated Testing

- Container integration tests using `docker compose` + `bats` (Bash Automated Testing System)
- Each Gherkin scenario in `docs/product/features/` maps to a test case
- CI via GitHub Actions: build image, run test suite, tear down

---

## Governance

| Field | Value |
|-------|-------|
| Constitution version | 1.0 |
| Ratified | 2026-02-23 |
| Last amended | 2026-02-23 |
| Amendment process | Update this file, commit with message prefixed `constitution:` |
