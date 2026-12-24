#!/bin/bash
# A common workflow to apply updates to the farm...
set -e
set -x
HOST_PATTERN="iemwebfarm"
INVENTORY_DIR="/home/akrherz/projects/infra-ansible/inventories"

for machine in $(ansible $HOST_PATTERN -i $INVENTORY_DIR --list-hosts | awk 'NR>1 {print $1}'); do
  # Enable the F5 denial script
  ssh -o GSSAPIAuthentication=no -o PreferredAuthentications=publickey "root@$machine" "sh /opt/iemwebfarm/scripts/f5util.sh ON"
  # Wait a minute for load to bleed away
  sleep 60
  # Run OS update
  ssh -o GSSAPIAuthentication=no -o PreferredAuthentications=publickey "root@$machine" "dnf -y update"
  # Copy miniconda
  rsync -a -H --delete -e "ssh -o GSSAPIAuthentication=no -o PreferredAuthentications=publickey" /opt/miniconda3 "mesonet@${machine}:/opt/"
  # git pull various repos
  ssh -o GSSAPIAuthentication=no -o PreferredAuthentications=publickey "mesonet@$machine" "cd /opt/iem && git pull && cd /opt/iemwebfarm && git pull"
  # Stop LDM
  ssh -o GSSAPIAuthentication=no -o PreferredAuthentications=publickey "meteor_ldm@$machine" "ldmadmin stop"
  # Restart machine
  ssh -o GSSAPIAuthentication=no -o PreferredAuthentications=publickey "root@$machine" "reboot"
done
