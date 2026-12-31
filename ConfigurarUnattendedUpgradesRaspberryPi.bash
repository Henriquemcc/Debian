#!/bin/bash

# Importing functions run_as_root, apt_install, get_os_type and add_origin_unattended_upgrades
source RunAsRoot.bash
source AptTools.bash
source OsInfo.bash
source UnattendedUpgradesTools.bash

# Running as root
run_as_root

# Installing Unattended Upgrades package
apt_install unattended-upgrades

# Configuring Unattended Upgrades
add_origin_unattended_upgrades '"${distro_id}:${distro_codename}-updates";'

# Configuring automatic updates
{
    echo "APT::Periodic::Update-Package-Lists \"1\";"
    echo "APT::Periodic::Unattended-Upgrade \"1\";"
} > "/etc/apt/apt.conf.d/20auto-upgrades"

# Enabling Unattended Upgrades
systemctl enable --now unattended-upgrades.service

# Restarting Unattended Upgrades service
systemctl restart unattended-upgrades.service