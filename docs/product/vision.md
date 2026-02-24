# Product Vision

## Problem

AI coding agents (Claude Code, Codex CLI) run with the full permissions of whoever invokes them. When a developer works on multiple projects from a single machine, a misbehaving or compromised agent in one project can read secrets from, write to, or corrupt another project. There is no lightweight way to sandbox agents per-project without heavyweight VM-per-project setups.

Meanwhile, developers increasingly want to supervise and direct AI coding sessions from mobile devices (e.g., commuting, away from desk). The tooling to bridge "remote mobile control" with "per-project sandboxing" doesn't exist as a cohesive solution.

## Vision

A single Docker container that acts as a **multi-tenant development sandbox**. Each project gets:

- **Its own Unix user** — file-system isolation via standard POSIX permissions (mode 700)
- **Its own Nix flake** — project-specific dependencies activate automatically on `cd` via direnv
- **SSH access** — each project user is reachable over SSH with key-based auth
- **Happy Coder integration** — AI sessions can be started, monitored, and controlled from the Happy Coder iOS app via E2E encrypted relay

One container. Many projects. Each project's AI agent is jailed to its own directory.

## Who It's For

- **Solo developers** running multiple projects who use AI coding assistants and want isolation between them
- **Developers who work from mobile** and want to kick off or supervise AI coding sessions from their phone
- **Security-conscious developers** who want a defense-in-depth layer between AI agents and their filesystem

## Core Experience

```
# One command to start a sandboxed AI session
./scripts/hcdc start my-web-app --tool claude

# The agent lands in /projects/my-web-app as user project-my-web-app
# It cannot see /projects/my-api
# direnv has already activated the project's nix flake
# Happy Coder connects to the relay — pick it up on your phone
```

## What This Is Not

- **Not a CI/CD system** — this is a development environment, not a build pipeline
- **Not a Kubernetes cluster** — one container, simple `docker compose up`
- **Not a full VM** — lightweight Unix user isolation, not hardware-level isolation
- **Not a SaaS platform** — runs on your machine, your projects, your keys

## Success Criteria

1. A developer can go from `git clone` to running an isolated AI session in under 5 minutes
2. An AI agent in project A cannot read or write files in project B
3. A developer can start and control a session entirely from the Happy Coder iOS app
4. Adding a new project requires editing `projects.yaml`, adding volume mounts to `docker-compose.yaml`, and restarting the container
