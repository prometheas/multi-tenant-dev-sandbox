# Agents

Instructions for AI coding agents working in this repository.

## Required Reading

Before brainstorming, planning, or verifying any work, read and follow:

1. **[Product Vision](docs/product/vision.md)** — the problem, target users, and success criteria
2. **[Constitution](docs/product/constitution.md)** — governing principles, tech stack constraints, code quality standards, and security requirements

These documents are authoritative. If your plan or implementation contradicts them, the documents win. If you believe a document is wrong, flag it — don't silently deviate.

## Implementation Plans

Active plans live in `docs/plans/`. When a plan exists for your task, follow it. Plans reference the vision and constitution and have already been reviewed for consistency.

## Commit Conventions

- Never include `Co-Authored-By` or other AI attribution in commit messages on the main branch
- This applies to direct commits and squash merge commits
- Use conventional commit prefixes: `feat:`, `fix:`, `docs:`, `chore:`, `constitution:`
- Write commit messages that explain *why*, not just *what*

## Code Standards

Refer to the constitution's **Code Quality Standards** section for shell script, Dockerfile, Nix, and configuration conventions. Key rules:

- Shell scripts: `set -euo pipefail`, quoted variables, `#!/usr/bin/env bash`
- Dockerfile: commented `RUN` layers, `--no-install-recommends`, cache-ordered
- Nix: flakes only, `nixpkgs-unstable`, explicit unfree allowlist
- Config: `projects.yaml` is gitignored; `projects.example.yaml` is committed

### Naming Things

- use kebab-case for all file and directory names UNLESS an alternative naming convention is functionally REQUIRED

