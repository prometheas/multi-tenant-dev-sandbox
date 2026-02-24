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
