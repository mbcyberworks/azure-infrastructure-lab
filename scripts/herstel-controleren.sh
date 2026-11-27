#!/bin/bash
# Leest de markering van de herstelde schijf, die als extra schijf aan vm-mh-web hangt. Draaien via Run Command op vm-mh-web.
# Gebruikt bij A12 (module 09). Met ro en noload wordt er niets naar de herstelde schijf geschreven.
# Kijk eerst met lsblk hoe de partitie heet. Bij mij was dat nvme0n2p1.
mkdir -p /mnt/herstel
mount -o ro,noload /dev/nvme0n2p1 /mnt/herstel
echo "Deze VM: $(hostname)"
echo "Herstelde schijf: $(cat /mnt/herstel/etc/hostname)"
cat /mnt/herstel/opt/mh/backup-marker.txt
umount /mnt/herstel
