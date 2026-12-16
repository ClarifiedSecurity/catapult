#!/usr/bin/env bash

set -e # exit when any command fails

# shellcheck disable=SC1091
source ./scripts/general/colors.sh

echo -e -n "${C_CYAN}"

##########################
# Catapult version check #
##########################

if [[ "$MAKEVAR_FREEZE_UPDATE" != 1 ]]; then

    # Checking if github.com is reachable
    echo -n -e "${C_YELLOW}"
    echo -e "Checking if GitHub is reachable..."
    echo -n -e "${C_RST}"
    if ! curl github.com --connect-timeout 5 -s > /dev/null; then
        echo -n -e "${C_RED}"
        echo -e "Cannot check for Catapult version!"
        echo -e "GitHub is not reachable, cannot check for updates. Please check your internet connection."
        echo -n -e "${C_RST}"

    else

        BRANCH="${MAKEVAR_CATAPULT_VERSION}"
        # This will get the current branch name or the tag
        LOCAL_BRANCH=$(git symbolic-ref -q --short HEAD || git describe --exact-match --tags)

        catapult_version_selector () {

            # Checking if the current branch is main or staging
            if [[ "$BRANCH" == "main" ]] || [[ "$BRANCH" == "staging" ]]; then

                git reset --hard "origin/$BRANCH"
                git switch "$BRANCH"
                git reset --hard "origin/$BRANCH"

            else

                git switch --detach "$BRANCH"

            fi

            echo -ne "${C_GREEN}"
            echo -e "Successfully changed to the ${C_CYAN}$BRANCH${C_GREEN} branch or tag"
            echo -e "Run ${C_CYAN}make start${C_GREEN} again to start the container..."
            echo -ne "${C_RST}"
            exit 0

        }

        # Checking for user is in the correct branch
        if [[ "$LOCAL_BRANCH" != "$BRANCH" ]]; then

            echo -n -e "${C_GREEN}"
            echo -e "You are not in the ${C_CYAN}$BRANCH${C_GREEN} branch or tag. Do you want to switch to there now?"
            echo -n -e "${C_RST}"

            while true; do
                echo -n -e "${C_YELLOW}"
                echo -n -e "Would you like to switch now (y/n)?"
                echo -e "${C_RST}"
                read -r response
                case $response in
                [Yy]*|yes)
                    catapult_version_selector
                    break
                    ;;
                [Nn]*|no)
                    echo -n -e "${C_YELLOW}"
                    echo -e "Not changing branch"
                    echo -n -e "${C_RST}"
                    break
                    ;;
                *)
                    echo -n -e "${C_RED}"
                    echo -e "Unknown response. Please answer yes or no."
                    echo -n -e "${C_RST}"
                    ;;
                esac
            done

        fi

        # Catapult update function
        catapult_update () {

            if [[ "$LOCAL_BRANCH" == "$BRANCH" ]]; then

                git fetch
                git reset --hard "origin/$BRANCH" # Resetting the branch to the latest commit
                git clean --force -d # Cleaning the branch from any untracked files

            else

                git fetch origin "$BRANCH:$BRANCH"
                echo -e "${C_YELLOW}"
                echo -e "You are not in the ${C_CYAN}$BRANCH${C_YELLOW} branch, make sure to rebase your ${C_CYAN}$LOCAL_BRANCH${C_YELLOW} branch with: ${C_CYAN}git rebase -i origin/$BRANCH"
                echo -e "${C_RST}"

            fi

            echo -e "${C_GREEN}"
            echo -e "Catapult updated to version $REMOTE_VERSION"
            echo -e "${C_RST}"

            # Not pulling Catapult image if the user id is not 1000
            # In that case the image will be built later locally
            if [[ "${MAKEVAR_HOST_USER_ID}" == 1000 ]]; then

                if [[ ${MAKEVAR_CATAPULT_VERSION} == "staging" ]]; then
                    UPDATE_MAKEVAR_IMAGE_TAG=${MAKEVAR_CATAPULT_VERSION}
                else
                    UPDATE_MAKEVAR_IMAGE_TAG=${REMOTE_VERSION}
                fi

                echo -e -n "${C_YELLOW}"
                echo -e "Updating Catapult Docker image..."
                echo -e -n "${C_RST}"
                ${MAKEVAR_SUDO_COMMAND} docker --context default pull "${MAKEVAR_CONTAINER_REGISTRY}/${MAKEVAR_IMAGE_NAME}:${UPDATE_MAKEVAR_IMAGE_TAG}"

            fi

            export CATAPULT_UPDATED=1 # Exporting the variable to be used in the make start

        }

        echo -n -e "${C_YELLOW}"
        echo -e "Checking for Catapult updates..."
        echo -n -e "${C_RST}"
        if [[ "$BRANCH" == "staging" ]]; then

            # Getting the local and remote commit hashes for the staging branch since version.yml is not updated there
            # Getting only the remote commit hash without fetching any objects
            REMOTE_HASH=$(git ls-remote origin "refs/heads/$BRANCH" | cut -f 1)
            REMOTE_VERSION="${REMOTE_HASH:0:7}"
            LOCAL_VERSION=$(git rev-parse --short=7 HEAD)

            # Only offering update when HEAD is behind the remote, not when it's ahead (e.g. local commits not yet pushed)
            git merge-base --is-ancestor "$REMOTE_HASH" HEAD 2>/dev/null && LOCAL_VERSION="$REMOTE_VERSION"

        elif [[ "$BRANCH" == "main" ]]; then

            # Getting the latest release version from the releases/latest redirect to avoid GitHub API rate limit
            REMOTE_VERSION=$(curl --silent --output /dev/null --write-out '%{redirect_url}' "https://github.com/ClarifiedSecurity/catapult/releases/latest")
            REMOTE_VERSION="${REMOTE_VERSION##*/v}"
            LOCAL_VERSION=$(cut -d ' ' -f 2 version.yml)

        else

            # Using curl to get the latest version from raw file GitHub to avoid Github API rate limit
            REMOTE_VERSION=$(curl --silent --fail "https://raw.githubusercontent.com/ClarifiedSecurity/catapult/$BRANCH/version.yml" | cut -d ' ' -f 2)
            LOCAL_VERSION=$(cut -d ' ' -f 2 version.yml)

        fi

        if [[ -z "$REMOTE_VERSION" ]]; then

            echo -n -e "${C_RED}"
            echo -e "Could not get the remote Catapult version, skipping update check..."
            echo -n -e "${C_RST}"

        elif [[ "$LOCAL_VERSION" != "$REMOTE_VERSION" ]]; then

            if [[ "$MAKEVAR_AUTO_UPDATE" == 1 ]]; then

                echo -n -e "${C_YELLOW}"
                echo -e "Current Catapult version is $LOCAL_VERSION"
                echo -e "Catapult version $REMOTE_VERSION is available, updating automatically..."
                if [[ "$LOCAL_BRANCH" == "main" ]]; then
                    echo -e "Changelog: https://github.com/ClarifiedSecurity/catapult/releases/tag/v$REMOTE_VERSION"
                fi
                echo -n -e "${C_RST}"
                catapult_update

            else

                echo -e "${C_YELLOW}"
                echo -e "Current Catapult version is $LOCAL_VERSION"
                echo -e "Catapult version ${C_CYAN}$REMOTE_VERSION${C_YELLOW} is available, do you want to update?"
                if [[ "$LOCAL_BRANCH" == "main" ]]; then
                    echo -e "Changelog: https://github.com/ClarifiedSecurity/catapult/releases/tag/v$REMOTE_VERSION"
                fi
                echo -n -e "${C_RST}"

                while true; do
                    echo -ne "${C_YELLOW}"
                    echo -e "Would you like to update now (y/n)?"
                    echo -ne "${C_RST}"
                    read -r response
                    case $response in
                    [Yy]*|yes)
                        catapult_update
                        break
                        ;;
                    [Nn]*|no)
                        echo -n -e "${C_YELLOW}"
                        echo -e "Not updating Catapult"
                        echo -n -e "${C_RST}"
                        break
                        ;;
                    *)
                        echo -n -e "${C_RED}"
                        echo -e "Unknown response. Please answer yes or no."
                        echo -n -e "${C_RST}"
                        ;;
                    esac
                done

            fi

        fi

    fi

else

    echo -n -e "${C_YELLOW}"
    echo -e "MAKEVAR_FREEZE_UPDATE set to 1, not offering Catapult component updates"
    echo -n -e "${C_RST}"

fi

echo -e -n "${C_RST}"