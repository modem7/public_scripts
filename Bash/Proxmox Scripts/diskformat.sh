#!/bin/bash
############################################################################
# This script simply formats a block device and mounts it to the data
# directory in a very safe manner by checking that the block device is
# completely empty
#
############################################################################
set -eu

# -y skips the confirmation
ASSUME_YES=0
if [ "${1:-}" = "-y" ]; then
  ASSUME_YES=1
  shift
fi

if [ $# -ne 2 ]
then
	echo "";
	echo "    Usage: ./${0} [-y] <block_device> <mount_directory>";
	echo;
	echo "    Example: ./${0} /dev/vdb /data";
	echo;
	echo "    -y skips the confirmation prompt";
	echo;
	echo "    To figure out the block devices on the machine use lsblk command";
	echo "";
	exit 1;
fi

BLOCK_DEVICE_PATH="${1}"
MOUNT_TO_DIR="${2}"

## SAFETY CHECK ###########################################################
if [[ ! -b "${BLOCK_DEVICE_PATH}" ]]; then
  echo "${BLOCK_DEVICE_PATH} IS NOT A BLOCK DEVICE"
  exit 1;
fi

# Check if the disk, or anything on it (partitions, LVM, swap), is mounted
MOUNTED=$(lsblk -nro MOUNTPOINT "${BLOCK_DEVICE_PATH}")
if [[ "${MOUNTED}" =~ [^[:space:]] ]]; then
  echo "BLOCK DEVICE ${BLOCK_DEVICE_PATH} ALREADY MOUNTED"
  exit 1;
fi

## SAFETY CHECK ###########################################################
# The disk must be provably blank. A check that fails counts as not blank
not_blank() {
  echo "BLOCK DEVICE ALREADY INITIALIZED OR NOT READABLE, WILL NOT PROCEED WITH SCRIPT ($1)";
  exit 1;
}

# One row means the disk only, no partitions or other devices on it
ROWS=$(lsblk -nro NAME "${BLOCK_DEVICE_PATH}") || not_blank "lsblk failed"
[[ -n "${ROWS}" && $(wc -l <<< "${ROWS}") -eq 1 ]] || not_blank "lsblk shows devices on it"

SIGNATURES=$(wipefs -n "${BLOCK_DEVICE_PATH}") || not_blank "wipefs failed"
[[ -z "${SIGNATURES}" ]] || not_blank "wipefs found a signature"

# blkid exits with 2 when it finds nothing
BLKID_RC=0
/sbin/blkid "${BLOCK_DEVICE_PATH}" || BLKID_RC=$?
[[ ${BLKID_RC} -eq 2 ]] || not_blank "blkid exit code ${BLKID_RC}"

## CONFIRM ################################################################
if [[ ${ASSUME_YES} -ne 1 ]]; then
  lsblk -o NAME,SIZE,TYPE,MODEL,SERIAL "${BLOCK_DEVICE_PATH}"
  read -r -p "Partition and format ${BLOCK_DEVICE_PATH}, mount at ${MOUNT_TO_DIR}? [y/N] " REPLY || REPLY=""
  if [[ ! "${REPLY}" =~ ^[Yy]([Ee][Ss])?$ ]]; then
    echo "Cancelled, nothing changed"
    exit 1;
  fi
fi

set -x
## CREATE PARTITION TABLE AND CREATE PARTITION
parted --script "${BLOCK_DEVICE_PATH}" mklabel gpt
parted --script "${BLOCK_DEVICE_PATH}" unit s
parted --script -a optimal "${BLOCK_DEVICE_PATH}" mkpart primary ext4 0% 100%

## NEEDED FOR lsblk TO REFRESH
echo "Sleeping 5 seconds"
sleep 5;

## FULL PATH OF THE NEW PARTITION, E.G. /dev/sdb1 OR /dev/nvme0n1p1
PARTITION=$(lsblk -lnpo NAME,TYPE "${BLOCK_DEVICE_PATH}" | awk '$2 == "part" {print $1}')

## SAFETY CHECK ###########################################################
# Exactly one partition is expected
if [[ ! -b "${PARTITION}" ]]; then
  echo "EXITING SINCE [${PARTITION}] IS NOT A SINGLE PARTITION";
  exit 1;
fi;

## Format it as ext4
mkfs.ext4 -m 2 "${PARTITION}"

## Create a mount directory at /data if does not exist
mkdir -p "${MOUNT_TO_DIR}"


# Mount it in /etc/fstab
UUID_STRING=`blkid -o export "${PARTITION}" | grep "^UUID"`
FSTABCOM=`sudo lshw -class disk -businfo | grep "$BLOCK_DEVICE_PATH" | awk '{$2=$3=$4=""; print $0}'`
echo -e "\n###$FSTABCOM" >> /etc/fstab
echo -e "$UUID_STRING ${MOUNT_TO_DIR} ext4 defaults,nofail 0 0" >> /etc/fstab

# Run mount -a
mount -a

# TO UNDO WHAT THE SCRIPT HAS DONE
# PLEASE DO NOT COMMENT THIS OUT, ONLY SERVES FOR DOCUMENTATION
# USE ONLY WHEN YOU ARE SURE WHAT YOU ARE DOING
# umount /dev/vdb1
# wipefs -a /dev/sdf1
# parted /dev/sdf rm 1
# wipefs -a /dev/sdf