#!/bin/sh
##Variables
SOURCEFOLDER=/home/alex/DockerApps #to backup non-docker volumes
DESTINATION=/var/hda/files/drives/drive12/downloads/Backups/dockerbackup/DockerApps.tar.gz #location where tar file will be saved to
#folder where the volume backups will be saved to
VOLUMEDEST=/var/hda/files/drives/drive12/downloads/Backups/dockerbackup

##Backup
#docker volume backup tool
sudo docker pull loomchild/volume-backup || echo "Pull failed, trying the local image" >&2

# Always restart the containers, even if a step fails or the script is interrupted
failed=0
fail() {
  echo "FAILED: $1" >&2
  failed=1
}
finish() {
  code=$?
  trap - EXIT
  trap '' HUP INT TERM
  #start all containers
  sudo docker container start $(sudo docker container ls -aq) || fail "container start"
  #stop guacamole to save resouces
  sudo docker container stop Guacamole
  #delete volume backup tool image
  sudo docker rmi loomchild/volume-backup
  [ "$code" -eq 0 ] && code=$failed
  exit "$code"
}
trap finish EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

# Write to a .tmp file first, so a failed run keeps the last good backup
save_volume() {
  file="$VOLUMEDEST/$1.tar.bz2"
  if sudo docker run -v "$1":/volume --rm loomchild/volume-backup backup -v - > "$file.tmp" && mv -f "$file.tmp" "$file"; then
    return
  fi
  rm -f "$file.tmp"
  fail "$1 backup"
}

#stop all containers
sudo docker container stop $(sudo docker container ls -aq) || fail "container stop"
#save_volume hda_NZBHydra2
#save_volume hda_Radarr
#save_volume hda_SABNZBD
#save_volume hda_Sonarrv3
#save_volume hda_Ombi
#save_volume hda_Tautulli
#save_volume hda_DDClient
#save_volume hda_DNSCrypt
save_volume hda_Dnsmasq
save_volume hda_Pihole
#save_volume hda_Letsencrypt
#save_volume hda_NginxConfig
#save_volume hda_NginxData
#save_volume hda_NginxDB
#save_volume hda_Xwiki-Data
#save_volume hda_Xwiki-DB

#create the backup
if ! { tar -cpzf "$DESTINATION.tmp" "$SOURCEFOLDER" && mv -f "$DESTINATION.tmp" "$DESTINATION"; }; then
  rm -f "$DESTINATION.tmp"
  fail "DockerApps backup"
fi

