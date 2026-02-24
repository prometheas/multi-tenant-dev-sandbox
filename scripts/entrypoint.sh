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
