#!/bin/bash

# Usage
# Change the PROJLOC variable to your docker-compose project directory.
#
# Alternatively, run the script with the -f flag.
# E.g. ./DockerCompose.sh -f /mnt/other/location
#
# Prune asks first. Use the -y flag to skip the question.

# Variables
PROJLOC="/mnt/folder/location" # Location of your Docker compose + env file

ASSUME_YES=0

# Change PROJLOC variable to user input if the -f flag is specified.
while getopts f:y flag
do
    case "${flag}" in
        f) DIR=${OPTARG};;
        y) ASSUME_YES=1;;
        *) echo "Usage: $0 [-f project_directory] [-y]"; exit 1;;
    esac
done

# Apply specified directory if created
if [ -v DIR ]
then
    PROJLOC="$DIR"
fi

PS1='Choose an option: '
options=("Pull" "Start" "Stop" "Top" "List Running" "Logs" "Prune" "Quit")
echo ""
select opts in "${options[@]}"; do
    case $opts in
        "Pull")
            echo "Pulling images"
            if [ -d "$PROJLOC" ] 
              then
                docker compose --project-directory "$PROJLOC" pull
                exec "$0" "$@"
              else
               echo "Error: Directory $PROJLOC does not exist."
               break
            fi
            ;;
        "Start")
            echo "(Re)Creating and starting containers"
            docker compose --project-directory "$PROJLOC" up -d --remove-orphans
            exec "$0" "$@"
            break
            ;;
        "Stop")
            echo "Stopping and removing containers, images and volumes."
            docker compose --project-directory "$PROJLOC" down
	        exec "$0" "$@"
            #break
            ;;
        "Top")
            echo "Displaying running processes."
            docker compose --project-directory "$PROJLOC" top
            exec "$0" "$@"
            ;;
        "List Running")
            echo "Displaying running containers."
            docker compose --project-directory "$PROJLOC" ps -a
            exec "$0" "$@"
            ;;
        "Logs")
            PS2='Choose an option: '
            # Create a list of files to display
            container_list=$(docker ps --format '{{.Names}}' | sort)
            echo -e "\nSelect which container you want to see logs for:\n"
            select container_name in ${container_list};
            do
              if [ -n "${container_name}" ]; then
              echo -e "\nYou've selected ${container_name}"
              fi
              break
              done
            docker logs --tail 50 "${container_name}"
            exec "$0" "$@"
            ;;
        "Prune")
            echo "Clearing Docker cache."
            REPLY=y
            if [ "$ASSUME_YES" -ne 1 ]; then
                read -r -p "Delete all stopped containers, unused images, networks and volumes? [y/N] " REPLY
            fi
            if [[ "$REPLY" =~ ^[Yy]([Ee][Ss])?$ ]]; then
                docker system prune -af --volumes
            else
                echo "Prune cancelled"
            fi
            exec "$0" "$@"
            ;;
	"Quit")
	    echo "Exiting script"
	    exit
	    ;;
        *) echo "invalid option $REPLY";;
    esac
done
