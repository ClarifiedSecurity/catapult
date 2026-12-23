#!/usr/bin/env bash

set -e

# shellcheck disable=SC1091
source ./scripts/general/colors.sh

# If ALLOW_HOST_SSH_ACCESS is set to true, then we will allow SSH access to the host from the container.
if [[ "${MAKEVAR_ALLOW_HOST_SSH_ACCESS}" == "true" ]]; then

  # Only supported on Linux.
  if [[ $(uname) == "Linux" ]]; then

    SSH_SERVICE=ssh
    if grep -q "arch" /etc/os-release; then
      SSH_SERVICE=sshd
    fi

    # Skipping sudo if the SSH service or its socket (socket activation) is already active
    if ! systemctl is-active --quiet "$SSH_SERVICE" "$SSH_SERVICE.socket"; then

      echo -n -e "${C_YELLOW}"
      echo -e "Starting SSH server on $(hostname)..."
      echo -n -e "${C_RST}"
      ${MAKEVAR_SUDO_COMMAND} systemctl start "$SSH_SERVICE"

    fi

  fi

fi
