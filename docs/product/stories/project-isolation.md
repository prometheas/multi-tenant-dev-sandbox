# Project Isolation

## Story: Projects are isolated from each other

**As** a developer running multiple projects,
**I want** each project's AI agent to be unable to access other projects' files,
**So that** a misbehaving or compromised agent in one project cannot affect my other work.

### Acceptance Criteria

- User `project-my-web-app` (uid 2001) cannot read or write `/projects/my-api/`
- User `project-my-api` (uid 2002) cannot read or write `/projects/my-web-app/`
- Each project directory has mode 700, owned by its specific user and group
- The Nix store (`/nix/store`) is readable by all users (safe — immutable, shared tooling)
- Global tools (git, node, direnv, happy-coder) are available to all users
- Project-specific dependencies (via direnv + nix flake) only activate in the correct project directory

### Threat Model

- **Mitigated:** AI agent in project A writes to project B → blocked by Unix permissions
- **Mitigated:** AI agent reads secrets from project B → blocked by Unix permissions
- **Not mitigated:** Side-channel via shared `/tmp` → future enhancement: per-user tmpdir
- **Not mitigated:** Resource exhaustion (CPU/memory) → future enhancement: cgroups per user
