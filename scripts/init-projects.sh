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
