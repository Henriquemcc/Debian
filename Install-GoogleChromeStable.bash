#!/bin/bash

# Importing functions run_as_root, apt_download_install and add_origin_unattended_upgrades
source RunAsRoot.bash
source AptTools.bash
source UnattendedUpgradesTools.bash

# Running as root
run_as_root

# Installing Google Chrome
apt_download_install https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb

# Configuring Unattended Upgrades to automatically update Chrome
add_origin_unattended_upgrades 'Google LLC:stable'