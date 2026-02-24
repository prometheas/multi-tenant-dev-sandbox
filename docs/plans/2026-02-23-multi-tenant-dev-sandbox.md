# Multi-Tenant Dev Sandbox Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a multi-tenant Docker sandbox where each project gets an isolated Unix user, its own nix flake for dependencies, and can be controlled remotely via Happy Coder iOS for safe AI-assisted coding.

**Architecture:** Debian slim container with Nix installed in multi-user daemon mode provides the base. An init system reads `projects.yaml` to create per-project Unix users with strict file isolation (700). SSH server enables remote access; Happy Coder + Claude Code / Codex CLI run as the project-specific user so the AI agent is sandboxed. direnv + nix-direnv auto-activate each project's flake on `cd`. A host-side launcher (`hcdc`) provides ergonomic entry points.

**Tech Stack:** Docker, Debian Bookworm slim, Nix (multi-user daemon, flakes), openssh-server, direnv, nix-direnv, happy-coder (npm), Claude Code (nix, unfree), OpenAI Codex CLI (npm), Bash

**Repo:** `~/Git-Repositories/Public/multi-tenant-dev-sandbox`

**Task flow:** Stories → Features → Implementation → Verification

---

## Repo Structure

```
multi-tenant-dev-sandbox/
├── .devcontainer/
│   └── devcontainer.json
├── config/
│   └── projects.example.yaml      # example config, copy to projects.yaml
├── docs/
│   ├── plans/
│   │   └── 2026-02-23-multi-tenant-dev-sandbox.md   (this plan)
│   └── product/
│       ├── stories/
│       │   ├── admin-setup.md
│       │   ├── ai-coding-session.md
│       │   ├── project-isolation.md
│       │   └── remote-mobile-access.md
│       └── features/
│           ├── admin-management.feature
│           └── project-session.feature
├── scripts/
│   ├── init-projects.sh            # reads projects.yaml, creates users/dirs
│   ├── entrypoint.sh               # container entrypoint (starts sshd + keeps alive)
│   └── hcdc                        # host-side launcher command
├── Dockerfile
├── flake.nix                       # global container packages
├── docker-compose.yaml             # orchestrates container + volume mounts
├── .gitignore
└── README.md
```

---

## Phase 1: Product — Stories Inform Features

---

### Task 1: Initialize Repository

**Files:**
- Create: `~/Git-Repositories/Public/multi-tenant-dev-sandbox/`
- Create: `.gitignore`
- Create: `README.md`

**Step 1: Create repo directory**

Run: `mkdir -p ~/Git-Repositories/Public/multi-tenant-dev-sandbox`

**Step 2: Initialize git**

Run: `cd ~/Git-Repositories/Public/multi-tenant-dev-sandbox && git init`

**Step 3: Write .gitignore**

```gitignore
# Nix
result
.direnv/

# Node
node_modules/

# User config (contains local paths)
projects.yaml

# SSH keys
config/ssh/

# OS
.DS_Store
```

**Step 4: Write minimal README.md**

```markdown
# Multi-Tenant Dev Sandbox

A Docker-based development sandbox with per-project user isolation, Nix-managed dependencies, and Happy Coder integration for remote AI-assisted coding.

## Quick Start

1. `cp config/projects.example.yaml projects.yaml` and edit
2. `docker compose up -d`
3. `./scripts/hcdc start <project-name> --tool claude`
```

**Step 5: Commit**

```bash
git add .gitignore README.md
git commit -m "chore: initialize repository"
```

---

### Task 2: User Stories

**Files:**
- Create: `docs/product/stories/admin-setup.md`
- Create: `docs/product/stories/ai-coding-session.md`
- Create: `docs/product/stories/project-isolation.md`
- Create: `docs/product/stories/remote-mobile-access.md`

**Step 1: Write admin-setup.md**

```markdown
# Admin Setup

## Story: Initialize the sandbox with projects

**As** a developer setting up the sandbox,
**I want to** define my projects in a config file and have the container auto-provision isolated environments,
**So that** I can start coding without manual user/permission management.

### Acceptance Criteria

- I copy `projects.example.yaml` to `projects.yaml` and fill in my projects
- `docker compose up -d` provisions a Unix user per project with unique UID/GID
- Each project directory has 700 permissions owned by its project user
- SSH authorized_keys are configured per project user from the config
- I can verify setup with `hcdc list` showing all projects and their UIDs

### Workflow

1. `cp config/projects.example.yaml projects.yaml`
2. Edit `projects.yaml` — add projects, set host paths, UIDs, SSH keys
3. Add volume mounts to `docker-compose.yaml` for each project
4. `docker compose up -d`
5. `hcdc list` → see all projects provisioned
6. `hcdc status` → container is running
```

**Step 2: Write ai-coding-session.md**

```markdown
# AI Coding Session

## Story: Launch an AI-assisted coding session for a project

**As** a developer,
**I want to** run a single command to start a Claude Code or Codex session inside my project's isolated environment,
**So that** I can use AI coding assistance that is sandboxed to only my project's files.

### Acceptance Criteria

- `hcdc start my-project --tool claude` opens a Happy Coder session wrapping Claude Code
- `hcdc start my-project --tool codex` opens an OpenAI Codex CLI session
- The session runs as the project-specific Unix user
- The AI tool can only read/write files in the project directory
- direnv auto-activates the project's nix flake dependencies before the tool starts
- Default tool is configurable in `projects.yaml` (`settings.default_tool`)

### Workflow

1. `hcdc start my-web-app` → SSH as `project-my-web-app`, cd to project, direnv activates, `happy` starts
2. Claude Code launches within the Happy Coder wrapper
3. AI agent can modify files in `/projects/my-web-app` only
4. Session ends when the user exits the tool
```

**Step 3: Write project-isolation.md**

```markdown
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
```

**Step 4: Write remote-mobile-access.md**

```markdown
# Remote Mobile Access

## Story: Control a coding session from my phone via Happy Coder

**As** a developer away from my computer,
**I want to** start and monitor AI coding sessions from my phone using the Happy Coder iOS app,
**So that** I can oversee or direct coding work remotely while the agent runs safely in the sandbox.

### Acceptance Criteria

- Happy Coder CLI (`happy`) is available inside the container
- When launched as a project user, it connects to the Happy Coder relay with E2E encryption
- The Happy Coder iOS app can connect to the relay and see the session
- I can issue commands via the iOS app that execute within the project's sandboxed context
- The agent inherits the project user's permissions — cannot escape the project boundary
- SSH server accepts key-based connections on the configured port (default 2222)

### Workflow

1. From phone: open Happy Coder iOS app
2. From host (or cron/automation): `hcdc start my-web-app --tool claude`
3. Happy Coder CLI starts in container → connects to relay
4. iOS app picks up the session → full control
5. All commands execute as `project-my-web-app` in `/projects/my-web-app`
```

**Step 5: Commit**

```bash
git add docs/product/stories/
git commit -m "docs: add user stories for sandbox capabilities"
```

---

### Task 3: Gherkin Feature Scenarios

These features are derived from the user stories and will drive the implementation tasks that follow.

**Files:**
- Create: `docs/product/features/admin-management.feature`
- Create: `docs/product/features/project-session.feature`

**Step 1: Write admin-management.feature**

```gherkin
Feature: Admin Management
  As a sandbox administrator
  I want to manage projects and their isolated environments
  So that each project has a secure, reproducible development setup

  Background:
    Given the sandbox container is built from the Dockerfile
    And a valid "projects.yaml" exists with at least two projects

  Scenario: Provision project users on container start
    When I run "docker compose up -d"
    Then the container should start successfully
    And a Unix user "project-my-web-app" with uid 2001 should exist
    And a Unix user "project-my-api" with uid 2002 should exist
    And "/projects/my-web-app" should be owned by "project-my-web-app"
    And "/projects/my-api" should be owned by "project-my-api"

  Scenario: Project directories have strict permissions
    Given the container is running with initialized projects
    Then "/projects/my-web-app" should have mode "700"
    And "/projects/my-api" should have mode "700"

  Scenario: SSH authorized keys are configured per project user
    Given the container is running with initialized projects
    And the project "my-web-app" has an ssh_pubkey configured
    Then "/home/project-my-web-app/.ssh/authorized_keys" should contain the public key
    And "/home/project-my-web-app/.ssh" should have mode "700"

  Scenario: List configured projects
    When I run "hcdc list"
    Then the output should contain "my-web-app"
    And the output should contain "uid=2001"
    And the output should contain "my-api"
    And the output should contain "uid=2002"

  Scenario: Check container status
    Given the container is running
    When I run "hcdc status"
    Then the output should contain "dev-sandbox"
    And the output should show the container is running

  Scenario: Re-initialize without data loss
    Given the container is running with initialized projects
    And project "my-web-app" has files in its directory
    When the container restarts
    Then the project files should still exist
    And the user permissions should be reapplied
```

**Step 2: Write project-session.feature**

```gherkin
Feature: Project Sessions
  As a developer
  I want to work on projects in isolated, dependency-managed sessions
  So that each project has the right tools and cannot interfere with other projects

  Background:
    Given the sandbox container is running
    And projects "my-web-app" and "my-api" are initialized
    And "my-web-app" has a flake.nix declaring nodejs and bun
    And "my-web-app" has an .envrc containing "use flake"

  # ── Shell sessions ──────────────────────────────────────────

  Scenario: Open a shell session for a project
    When I run "hcdc shell my-web-app"
    Then I should be logged in as "project-my-web-app"
    And the working directory should be "/projects/my-web-app"
    And "whoami" should output "project-my-web-app"

  Scenario: direnv activates project dependencies on cd
    Given I have a shell session for "my-web-app"
    When I cd into "/projects/my-web-app"
    Then direnv should activate the project's nix flake
    And "which node" should resolve to a nix store path
    And "which bun" should resolve to a nix store path

  Scenario: Shell session cannot access other projects
    Given I have a shell session for "my-web-app"
    When I run "ls /projects/my-api"
    Then the command should fail with "Permission denied"
    When I run "cat /projects/my-api/package.json"
    Then the command should fail with "Permission denied"

  # ── AI coding sessions ──────────────────────────────────────

  Scenario: Start a Claude Code session via Happy Coder
    When I run "hcdc start my-web-app --tool claude"
    Then an SSH session should open as "project-my-web-app"
    And the working directory should be "/projects/my-web-app"
    And direnv should have activated the project dependencies
    And the "happy" command should be running

  Scenario: Start a Codex CLI session
    When I run "hcdc start my-web-app --tool codex"
    Then an SSH session should open as "project-my-web-app"
    And the working directory should be "/projects/my-web-app"
    And the "codex" command should be running

  Scenario: Default AI tool is used when --tool is omitted
    Given projects.yaml has settings.default_tool set to "claude"
    When I run "hcdc start my-web-app"
    Then the "happy" command should be running

  # ── Remote access (Happy Coder iOS flow) ────────────────────

  Scenario: SSH into project user directly
    When I SSH to "project-my-web-app@localhost" on port 2222
    Then I should be authenticated via public key
    And I should be logged in as "project-my-web-app"

  Scenario: Happy Coder connects to relay from container
    Given I have an SSH session as "project-my-web-app"
    When I run "happy" in "/projects/my-web-app"
    Then happy-coder should start and connect to the relay server
    And the session should be available in the Happy Coder iOS app

  # ── Isolation verification ──────────────────────────────────

  Scenario: AI agent in project A cannot modify project B
    Given Claude Code is running as "project-my-web-app"
    When the agent attempts to write to "/projects/my-api/hack.txt"
    Then the write should fail with a permission error
    And no file should be created in "/projects/my-api/"

  Scenario: AI agent can modify files in its own project
    Given Claude Code is running as "project-my-web-app"
    When the agent creates a file "/projects/my-web-app/new-feature.ts"
    Then the file should exist with owner "project-my-web-app"
```

**Step 3: Commit**

```bash
git add docs/product/features/
git commit -m "docs: add Gherkin feature scenarios for admin and project sessions"
```

---

## Phase 2: Implementation — Driven by Features

---

### Task 4: projects.yaml Schema and Example

**Implements:** Admin Management feature — project configuration

**Files:**
- Create: `config/projects.example.yaml`

**Step 1: Write example config**

```yaml
# projects.yaml — maps projects to isolated container users
# Copy this file to projects.yaml and customize.

projects:
  my-web-app:
    repo: git@github.com:yanni/my-web-app.git
    host_path: ~/Git-Repositories/my-web-app     # mounted into container
    container_path: /projects/my-web-app
    uid: 2001
    gid: 2001
    ssh_pubkey: /etc/sandbox/ssh/my-web-app.pub   # container-side path (bind-mounted)

  my-api:
    repo: git@github.com:yanni/my-api.git
    host_path: ~/Git-Repositories/my-api
    container_path: /projects/my-api
    uid: 2002
    gid: 2002
    ssh_pubkey: /etc/sandbox/ssh/my-api.pub       # container-side path (bind-mounted)

# Global settings
settings:
  default_tool: claude          # claude | codex
  ssh_port: 2222                # host port mapped to container 22
  container_name: dev-sandbox
```

**Step 2: Commit**

```bash
git add config/projects.example.yaml
git commit -m "feat: add projects.yaml schema and example config"
```

---

### Task 5: Container flake.nix (Global Packages)

**Implements:** All features — provides the shared toolchain (direnv, nix-direnv, happy-coder deps, claude-code, codex deps)

**Files:**
- Create: `flake.nix`

**Step 1: Write flake.nix**

This provides the shared tooling available to ALL users. Project-specific deps come from each project's own flake.

```nix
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
```

**Step 2: Generate flake.lock**

Run: `nix flake lock`

Note: The lock file only pins input revisions (not system-specific derivations), so `nix flake lock` works on any platform including darwin.

**Step 3: Commit**

```bash
git add flake.nix flake.lock
git commit -m "feat: add global nix flake for container packages"
```

---

### Task 6: Dockerfile

**Implements:** Admin Management — "container is built from the Dockerfile"; all features depend on this

**Files:**
- Create: `Dockerfile`

**Step 1: Write Dockerfile**

```dockerfile
FROM debian:bookworm-slim

# ── Layer 1: System dependencies ──────────────────────────────
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
       ca-certificates \
       curl \
       git \
       xz-utils \
       sudo \
       openssh-server \
       locales \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /run/sshd \
    && sed -i 's/^#\s*en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen \
    && locale-gen

ENV LANG=en_US.UTF-8

# ── Layer 2: Admin user (runs init, has sudo for maintenance) ─
RUN useradd -m -s /bin/bash -u 1000 admin \
    && echo "admin ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/admin \
    && chmod 0440 /etc/sudoers.d/admin

# ── Layer 3: Install Nix (multi-user daemon) ─────────────────
# Multi-user mode is required so project users can evaluate flakes
# via direnv. The nix-daemon mediates store access for all users.
RUN curl -L https://nixos.org/nix/install | sh -s -- --daemon

RUN mkdir -p /etc/nix \
    && printf '%s\n' \
       'experimental-features = nix-command flakes' \
       'sandbox = false' \
       > /etc/nix/nix.conf

ENV PATH="/nix/var/nix/profiles/default/bin:${PATH}"

# ── Layer 4: Install global Nix packages from flake ──────────
COPY flake.nix flake.lock /tmp/sandbox-flake/

ENV NIXPKGS_ALLOW_UNFREE=1
RUN cd /tmp/sandbox-flake \
    && nix profile install --impure .#packages.x86_64-linux.default \
    && rm -rf /tmp/sandbox-flake

# ── Layer 5: Install npm-based tools globally ─────────────────
RUN npm install -g happy-coder @openai/codex

# ── Layer 6: Configure direnv + nix-direnv globally ──────────
RUN mkdir -p /etc/direnv \
    && printf 'source %s/share/nix-direnv/direnvrc\n' \
       "$(dirname "$(dirname "$(readlink -f "$(which direnv)")")")" \
       > /etc/direnv/direnvrc

# ── Layer 7: SSH configuration ────────────────────────────────
USER root

RUN sed -i \
    -e 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' \
    -e 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' \
    -e 's/^#\?PermitRootLogin.*/PermitRootLogin no/' \
    /etc/ssh/sshd_config

# ── Layer 8: Copy scripts ────────────────────────────────────
COPY scripts/init-projects.sh /usr/local/bin/init-projects
COPY scripts/entrypoint.sh /usr/local/bin/entrypoint
RUN chmod +x /usr/local/bin/init-projects /usr/local/bin/entrypoint

# ── Projects volume mount point ──────────────────────────────
RUN mkdir -p /projects

EXPOSE 22

ENTRYPOINT ["/usr/local/bin/entrypoint"]
```

**Step 2: Commit**

```bash
git add Dockerfile
git commit -m "feat: add Dockerfile with Nix, SSH, direnv layers"
```

---

### Task 7: Init Script (User/Project Setup)

**Implements:** Admin Management — "Provision project users on container start", "Project directories have strict permissions", "SSH authorized keys are configured"

**Files:**
- Create: `scripts/init-projects.sh`

**Step 1: Write init-projects.sh**

```bash
#!/usr/bin/env bash
set -euo pipefail

CONFIG="/etc/sandbox/projects.yaml"

if [ ! -f "$CONFIG" ]; then
    echo "No projects.yaml found at $CONFIG — skipping project init"
    exit 0
fi

# Source nix so yq/jq are available
export PATH="/nix/var/nix/profiles/default/bin:$PATH"

# Get list of project names
PROJECTS=$(yq -r '.projects | keys | .[]' "$CONFIG")

for PROJECT in $PROJECTS; do
    UID_VAL=$(yq -r ".projects.\"${PROJECT}\".uid" "$CONFIG")
    GID_VAL=$(yq -r ".projects.\"${PROJECT}\".gid" "$CONFIG")
    CONTAINER_PATH=$(yq -r ".projects.\"${PROJECT}\".container_path" "$CONFIG")
    SSH_PUBKEY_CONTENT=""

    # Read SSH pubkey if mounted
    PUBKEY_PATH=$(yq -r ".projects.\"${PROJECT}\".ssh_pubkey // \"\"" "$CONFIG")
    if [ -n "$PUBKEY_PATH" ] && [ -f "$PUBKEY_PATH" ]; then
        SSH_PUBKEY_CONTENT=$(cat "$PUBKEY_PATH")
    fi

    USERNAME="project-${PROJECT}"

    echo "==> Setting up project: ${PROJECT} (user: ${USERNAME}, uid: ${UID_VAL})"

    # Create group and user if they don't exist
    if ! getent group "$USERNAME" > /dev/null 2>&1; then
        groupadd --gid "$GID_VAL" "$USERNAME"
    fi

    if ! id "$USERNAME" > /dev/null 2>&1; then
        useradd \
            --uid "$UID_VAL" \
            --gid "$GID_VAL" \
            --create-home \
            --shell /bin/bash \
            "$USERNAME"
    fi

    USER_HOME=$(getent passwd "$USERNAME" | cut -d: -f6)

    # Configure shell to source nix and direnv
    cat > "${USER_HOME}/.bashrc" << 'BASHRC'
# Nix (multi-user daemon mode — profile is system-wide)
if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
    . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

# direnv
eval "$(direnv hook bash)"
BASHRC

    # Set up SSH authorized_keys
    if [ -n "$SSH_PUBKEY_CONTENT" ]; then
        mkdir -p "${USER_HOME}/.ssh"
        echo "$SSH_PUBKEY_CONTENT" > "${USER_HOME}/.ssh/authorized_keys"
        chmod 700 "${USER_HOME}/.ssh"
        chmod 600 "${USER_HOME}/.ssh/authorized_keys"
        chown -R "${USERNAME}:${USERNAME}" "${USER_HOME}/.ssh"
    fi

    # Set project directory ownership and permissions
    if [ -d "$CONTAINER_PATH" ]; then
        chown -R "${USERNAME}:${USERNAME}" "$CONTAINER_PATH"
        chmod 700 "$CONTAINER_PATH"
    fi

    # Trust direnv for the project directory
    sudo -u "$USERNAME" bash -c "
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
        if [ -f '${CONTAINER_PATH}/.envrc' ]; then
            direnv allow '${CONTAINER_PATH}'
        fi
    "

    echo "    done: ${PROJECT} ready"
done

echo "==> All projects initialized"
```

**Step 2: Commit**

```bash
git add scripts/init-projects.sh
git commit -m "feat: add init script for per-project user creation and isolation"
```

---

### Task 8: Entrypoint Script

**Implements:** Admin Management — "container should start successfully", SSH host key generation

**Files:**
- Create: `scripts/entrypoint.sh`

**Step 1: Write entrypoint.sh**

```bash
#!/usr/bin/env bash
set -euo pipefail

echo "==> Initializing dev sandbox..."

# Start nix-daemon (required for project users to evaluate flakes)
echo "==> Starting nix-daemon..."
nix-daemon &

# Run project initialization (creates users, sets permissions)
/usr/local/bin/init-projects

# Generate SSH host keys if they don't exist (first run)
if [ ! -f /etc/ssh/ssh_host_ed25519_key ]; then
    ssh-keygen -A
fi

echo "==> Starting SSH server on port 22..."
exec /usr/sbin/sshd -D -e
```

**Step 2: Commit**

```bash
git add scripts/entrypoint.sh
git commit -m "feat: add entrypoint script with init + sshd"
```

---

### Task 9: docker-compose.yaml

**Implements:** Admin Management — container orchestration, volume mounts, port mapping

**Files:**
- Create: `docker-compose.yaml`

**Step 1: Write docker-compose.yaml**

```yaml
services:
  sandbox:
    build: .
    container_name: dev-sandbox
    hostname: dev-sandbox
    restart: unless-stopped

    ports:
      - "${SSH_PORT:-2222}:22"              # SSH
      - "3000-3010:3000-3010"               # dev server port range

    volumes:
      # Config
      - ./projects.yaml:/etc/sandbox/projects.yaml:ro

      # SSH public keys — one per project, matching ssh_pubkey paths in projects.yaml
      # These are examples; update to match your projects.yaml
      # - ~/.ssh/id_ed25519.pub:/etc/sandbox/ssh/my-web-app.pub:ro
      # - ~/.ssh/id_ed25519.pub:/etc/sandbox/ssh/my-api.pub:ro

      # Nix store persistence (avoids re-downloading on rebuild)
      - nix-store:/nix

      # Project mounts — one per project, matching container_path in projects.yaml
      # These are examples; update to match your projects.yaml
      # - ~/Git-Repositories/my-web-app:/projects/my-web-app
      # - ~/Git-Repositories/my-api:/projects/my-api

    environment:
      - NIXPKGS_ALLOW_UNFREE=1

volumes:
  nix-store:
```

Note: Project volume mounts must be added manually to match `projects.yaml`. Explicit is better than magic.

**Step 2: Commit**

```bash
git add docker-compose.yaml
git commit -m "feat: add docker-compose with SSH, nix store volume, project mounts"
```

---

### Task 10: Host Launcher Command (`hcdc`)

**Implements:** Project Sessions — "hcdc shell", "hcdc start --tool", "hcdc list", "hcdc status"; Admin Management — "List configured projects", "Check container status"

**Files:**
- Create: `scripts/hcdc`

**Step 1: Write hcdc**

```bash
#!/usr/bin/env bash
set -euo pipefail

# hcdc — Happy Coder Dev Container launcher
# Usage:
#   hcdc start <project> [--tool claude|codex]
#   hcdc shell <project>
#   hcdc list
#   hcdc status

SCRIPT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONFIG="${SCRIPT_DIR}/projects.yaml"
SSH_PORT="${SSH_PORT:-2222}"

usage() {
    cat <<EOF
Usage: hcdc <command> [args]

Commands:
  start <project> [--tool claude|codex]   Launch AI coding session for project
  shell <project>                         Open shell in project environment
  list                                    List configured projects
  status                                  Show container status
EOF
    exit 1
}

require_config() {
    if [ ! -f "$CONFIG" ]; then
        echo "Error: projects.yaml not found at $CONFIG"
        echo "Run: cp config/projects.example.yaml projects.yaml"
        exit 1
    fi
}

get_project_user() {
    local project="$1"
    echo "project-${project}"
}

get_project_path() {
    local project="$1"
    yq -r ".projects.\"${project}\".container_path" "$CONFIG"
}

get_default_tool() {
    yq -r '.settings.default_tool // "claude"' "$CONFIG"
}

cmd_start() {
    local project="${1:?Error: project name required}"
    shift

    local tool
    tool=$(get_default_tool)

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --tool) tool="$2"; shift 2 ;;
            *) echo "Unknown option: $1"; exit 1 ;;
        esac
    done

    local user
    user=$(get_project_user "$project")
    local project_path
    project_path=$(get_project_path "$project")

    local tool_cmd
    case "$tool" in
        claude) tool_cmd="happy" ;;           # happy-coder wraps claude-code
        codex)  tool_cmd="codex" ;;
        *)      echo "Unknown tool: $tool (expected: claude, codex)"; exit 1 ;;
    esac

    # Forward API keys from host environment to the session
    local env_fwd=""
    [ -n "${ANTHROPIC_API_KEY:-}" ] && env_fwd+="ANTHROPIC_API_KEY='${ANTHROPIC_API_KEY}' "
    [ -n "${OPENAI_API_KEY:-}" ]    && env_fwd+="OPENAI_API_KEY='${OPENAI_API_KEY}' "

    echo "Starting ${tool} session for project '${project}' as user '${user}'..."
    ssh -t -p "$SSH_PORT" "${user}@localhost" \
        "cd ${project_path} && eval \"\$(direnv export bash 2>/dev/null)\" && ${env_fwd}${tool_cmd}"
}

cmd_shell() {
    local project="${1:?Error: project name required}"
    local user
    user=$(get_project_user "$project")
    local project_path
    project_path=$(get_project_path "$project")

    echo "Opening shell for project '${project}' as user '${user}'..."
    ssh -t -p "$SSH_PORT" "${user}@localhost" \
        "cd ${project_path} && exec bash --login"
}

cmd_list() {
    require_config
    echo "Configured projects:"
    yq -r '.projects | keys | .[]' "$CONFIG" | while read -r name; do
        local path
        path=$(yq -r ".projects.\"${name}\".container_path" "$CONFIG")
        local uid
        uid=$(yq -r ".projects.\"${name}\".uid" "$CONFIG")
        printf "  %-20s uid=%-6s path=%s\n" "$name" "$uid" "$path"
    done
}

cmd_status() {
    docker ps --filter "name=dev-sandbox" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
}

# ── Main ──────────────────────────────────────────────────────
case "${1:-}" in
    start)  require_config; shift; cmd_start "$@" ;;
    shell)  require_config; shift; cmd_shell "$@" ;;
    list)   require_config; cmd_list ;;
    status) cmd_status ;;
    *)      usage ;;
esac
```

**Step 2: Commit**

```bash
git add scripts/hcdc
git commit -m "feat: add hcdc host launcher for project sessions"
```

---

### Task 11: Devcontainer Configuration

**Implements:** VS Code access as an alternative to SSH

**Files:**
- Create: `.devcontainer/devcontainer.json`

**Step 1: Write devcontainer.json**

```json
{
  "name": "Dev Sandbox",
  "dockerComposeFile": "../docker-compose.yaml",
  "service": "sandbox",
  "workspaceFolder": "/projects",
  "remoteUser": "admin",
  "customizations": {
    "vscode": {
      "settings": {
        "terminal.integrated.defaultProfile.linux": "bash",
        "editor.formatOnSave": true,
        "editor.tabSize": 2
      },
      "extensions": [
        "esbenp.prettier-vscode",
        "dbaeumer.vscode-eslint",
        "jnoortheen.nix-ide",
        "mkhl.direnv",
        "eamodio.gitlens",
        "usernamehw.errorlens"
      ]
    }
  },
  "forwardPorts": [3000, 5173, 8080]
}
```

**Step 2: Commit**

```bash
git add .devcontainer/devcontainer.json
git commit -m "feat: add devcontainer config for VS Code integration"
```

---

### Task 12: Per-Project Setup Documentation

**Implements:** Project Sessions — "direnv activates project dependencies on cd"

This doesn't go in the sandbox repo — it documents what each PROJECT repo needs.

**Step 1: Add to README.md — "Per-Project Setup" section**

Each project repo needs two files at its root:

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

**Step 2: Commit**

```bash
git add README.md
git commit -m "docs: add per-project flake and direnv setup instructions"
```

---

## Phase 3: Verification — Validates Features

---

### Task 13: End-to-End Verification

Each step below maps to specific Gherkin scenarios from the feature files.

**Step 1: Build the container**

Run: `docker compose build`
Expected: Image builds successfully through all layers.

**Step 2: Create a test projects.yaml**

```bash
cp config/projects.example.yaml projects.yaml
# Edit to point host_path to a real local repo
```

**Step 3: Add project volume mounts to docker-compose.yaml**

Uncomment/add the bind mounts for the test projects.

**Step 4: Start the container** *(validates: Admin Management — "Provision project users")*

Run: `docker compose up -d`
Expected: Container starts, init-projects runs, SSH server is listening.

**Step 5: Verify project isolation** *(validates: Project Sessions — "cannot access other projects")*

```bash
./scripts/hcdc shell my-web-app

whoami                    # → project-my-web-app
id                        # → uid=2001
ls /projects/my-web-app   # → works
ls /projects/my-api       # → Permission denied
```

**Step 6: Verify direnv activation** *(validates: Project Sessions — "direnv activates project dependencies")*

```bash
./scripts/hcdc shell my-web-app
cd /projects/my-web-app
which node                # → should resolve from project flake
```

**Step 7: Verify Happy Coder launch** *(validates: Project Sessions — "Start a Claude Code session")*

```bash
./scripts/hcdc start my-web-app --tool claude
# Should SSH in as project user, cd to project, and start happy
```

**Step 8: Verify SSH from external** *(validates: Project Sessions — "SSH into project user directly")*

```bash
ssh -p 2222 project-my-web-app@localhost
# Should land in project user's home
# Then: cd /projects/my-web-app && happy
```

---

## Security Notes

- **Per-project users** with 700 permissions mean agents can't cross project boundaries
- **SSH key-based auth only** — passwords disabled
- **Root login disabled** over SSH
- The `admin` user has sudo but is NOT exposed over SSH for project work — it's only for container maintenance
- **Nix store is shared via nix-daemon** — all users can read `/nix/store` (safe, it's immutable); the daemon mediates writes so project users can evaluate flakes without direct store access
- **Automatic dependency activation** — direnv + nix-direnv + `use flake` in each project's `.envrc` means dependencies activate on `cd`, no manual `nix develop` needed
