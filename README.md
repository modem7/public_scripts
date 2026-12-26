# public_scripts
Scripts for the general public

Please give the repo a star if it's useful for you!

[!["Buy Me A Coffee"](https://www.buymeacoffee.com/assets/img/custom_images/orange_img.png)](https://www.buymeacoffee.com/modem7)

I use many of these scripts in my day to day, and thought it'd be useful to have them available publicly. 

Please note that any secure values like API keys etc have been scrubbed and/or random values generated for the purposes of sharing.

## Where to start

The scripts most worth your time. Read a script before you run it: most need root and several change the host.

| Script | What it does | Runs on |
| --- | --- | --- |
| [Ubuntu Cloud Template](Bash/Proxmox%20Scripts/Ubuntu%20Cloud%20Template/) | Builds Ubuntu cloud-init VM templates from per-template profiles; `--verify` checks a clone of each | Proxmox VE host |
| [create-lxc.sh](Bash/Proxmox%20Scripts/LXC%20Template/create-lxc.sh) | Creates and sets up an Ubuntu, Debian or Kali container, or turns it into a template | Proxmox VE host |
| [zfs-tune.sh](Bash/Proxmox%20Scripts/zfs-tune.sh) | Applies ZFS performance tuning, with a dry run, a confirmation step and a rollback script | Proxmox VE host |
| [vm-disk-triage.sh](Bash/Server%20scripts/vm-disk-triage.sh) | Read-only report of what is filling the disk on a Docker host | Linux |
| [vm-disk-fix.sh](Bash/Server%20scripts/vm-disk-fix.sh) | Companion to the triage script; a dry run unless you pass `--apply` | Linux |
| [zram-to-zswap.sh](Bash/Server%20scripts/zram-to-zswap.sh) | Moves a host from zram-config to zswap, with backup and revert | Linux |
| [claude-code-vm-setup.sh](Bash/AI/Claude/claude-code-vm-setup.sh) | Sets up a Claude Code development environment on an existing VM | Ubuntu 24.04 |

The rest is in [Bash](Bash/), [Batch + Powershell](Batch%20+%20Powershell/) and [Misc](Misc/). Much of it is older and written for my own machines, so expect to edit paths and names.
