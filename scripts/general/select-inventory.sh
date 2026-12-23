#!/usr/bin/env bash

# shellcheck disable=SC1091
source /srv/scripts/general/colors.sh

# Creating completion folder
COMPLETION_DIR="/tmp/catapult_completion"
mkdir -p "${COMPLETION_DIR}"

# Inventory selection script for Catapult.
# This script is used to select the inventory folder for the current project.
# It will search for all inventory folders in /srv/inventories and
# if any of them contains .yml, .yaml or .ini files then it will be added to the list of available projects.
SEARCH_DIR="/srv/inventories"
FOLDERS=()
while IFS= read -r line; do
  FOLDERS+=("$line")
done < <(
  find -L "$SEARCH_DIR" -name .git -prune -o -type d -name "inventory" -exec sh -c '
    for dir do
      if find -L "$dir" -maxdepth 1 \( -name "*.yml" -o -name "*.yaml" -o -name "*.ini" \) -print -quit | grep -q .; then
        printf "%s\n" "$(dirname "$dir")"
      fi
    done
  ' sh {} + 2>/dev/null | sort -u
)

#--------------------End of variables, start of script--------------------#

# This function copies the start.yml (playbook file) from /srv/inventories to the selected project folder
# This is done so some of the Ansible's native functionality will work properly (playbook_dir var, project specific plugins, etc.)
function playbook_copy() {

    if grep -qxF "/playbook.yml" "$selected_folder/.gitignore"; then
        echo -n
    else
        echo -ne "${C_YELLOW}"
        echo -e "Adding playbook.yml to .gitignore..."
        echo -e "Don't forget to commit the updated ${C_CYAN}.gitignore${C_YELLOW} file."
        echo -e "\n/playbook.yml" >> "$selected_folder/.gitignore"
        echo -ne "${C_RST}"
    fi

    echo -ne "${C_YELLOW}"
    echo -e "Copying playbook file to ${C_CYAN}$(basename "$selected_folder")${C_YELLOW} project..."

    # Checking if custom start.yml if it exists
    if [[ -f /srv/custom/start.yml ]]; then
        echo -e "Using custom playbook from Catapult Customizer..."
        cp -f /srv/custom/start.yml "$selected_folder/playbook.yml" || echo -e "${C_RED}Failed to copy playbook file.${C_RST}"
    else
        cp -f /srv/defaults/start.yml "$selected_folder/playbook.yml" || echo -e "${C_RED}Failed to copy playbook file.${C_RST}"
    fi

    # Unique Ansible retry files save path for each project and shell session
    local retry_dir_name
    retry_dir_name="$(basename "$selected_folder")"
    export ANSIBLE_RETRY_FILES_SAVE_PATH="/tmp/${retry_dir_name}_retry_$$"
    export CTP_SESSION_RETRY_FILE="@${ANSIBLE_RETRY_FILES_SAVE_PATH}/playbook.retry"
    rm -f "$selected_folder/playbook.retry"
    rm -f "$selected_folder/start.retry"

    echo -ne "${C_RST}"
}

# This function checks if the inventory.ini or inventory.yml file exists in the selected project folder and if it does then moves it to inventory folder.
# This is needed to migrate from static inventory file to dynamic inventory folder structure.
# This function will be executed on every project selection to make sure the migration is done for all projects.
function migrate_inventory() {

    if [[ -d "$selected_folder/inventory" ]]; then
        echo -ne
    else
        echo -ne "${C_YELLOW}"
        echo -e "Migrating ${C_CYAN}inventory.ini${C_YELLOW} and ${C_CYAN}inventory.yml${C_YELLOW} to ${C_CYAN}$selected_folder/inventory${C_YELLOW} folder..."
        mkdir -p "$selected_folder/inventory"
        if [[ -f "$selected_folder/inventory.ini" ]]; then
            mv "$selected_folder/inventory.ini" "$selected_folder/inventory/02_inventory.ini"
        fi
        if [[ -f "$selected_folder/inventory.yml" ]]; then
            mv "$selected_folder/inventory.yml" "$selected_folder/inventory/01_inventory.yml"
        fi
        echo -e "Don't forget to commit the changes to your repository."
        echo -ne "${C_RST}"
    fi
    echo -ne "${C_RST}"
}

# This project checks if the current project has a scripts/catapult-project-customizer.sh file.
# If present then sources it with load parameter on entering the project and with unload parameter on exiting the project.
function project_customization_loader() {

    if [[ -f "$(pwd)/scripts/catapult-project-customizer.sh" ]]; then
        echo -ne "${C_YELLOW}"
        echo -e "Unloading $(basename "$(pwd)") project customizer..."
        echo -ne "${C_RST}"
        # shellcheck disable=SC1091
        source "$(pwd)/scripts/catapult-project-customizer.sh" unload
    fi

    if [[ -f "$selected_folder/scripts/catapult-project-customizer.sh" ]]; then
        echo -ne "${C_YELLOW}"
        echo -e "Loading $(basename "$selected_folder") project customizer..."
        echo -ne "${C_RST}"
        # shellcheck disable=SC1091
        source "$selected_folder/scripts/catapult-project-customizer.sh" load
    fi
}

# Function to select inventory
function inventory_selector() {
    if [ ${#FOLDERS[@]} -eq 1 ]; then

        selected_folder=${FOLDERS[1]}
        echo -e "Your project's path is: ${C_GREEN}$selected_folder${C_RST}"
        playbook_copy
        migrate_inventory
        project_customization_loader
        # shellcheck disable=SC2164
        cd "$selected_folder"

    elif [ ${#FOLDERS[@]} -gt 0 ]; then

        for i in $(seq 1 ${#FOLDERS}); do

            folder_name=$(basename "${FOLDERS[i]}")
            echo -e "$i. ${C_GREEN}$folder_name${C_RST}"

        done

        echo -n "Select project: "
        read -r choice
        choice=$((choice))

        if (($choice >= 1 && choice <= ${#FOLDERS[@]})); then

            selected_folder=${FOLDERS[choice]}
            echo -e "Your project's path is: ${C_GREEN}$selected_folder${C_RST}"
            playbook_copy
            migrate_inventory
            project_customization_loader
            # shellcheck disable=SC2164
            cd "$selected_folder"
            touch "${COMPLETION_DIR}/$(basename "$selected_folder")_hosts" # This is to avoid completion errors if the inventory_generator function fails

        else

            echo -ne "${C_RED}"
            echo "Invalid project selection."
            echo -ne "${C_RST}"
            # shellcheck disable=SC2164
            cd /srv

        fi

    else

        echo "No projects found in /srv/inventories"

    fi

}

inventory_selector

# Including the inventory completion generator
/srv/scripts/general/generate-inventory-completion.sh
