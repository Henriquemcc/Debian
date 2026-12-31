#!/bin/bash

# Importing functions run_as_root and add_origin_unattended_upgrades
dir="$(dirname -- "${BASH_SOURCE[0]}")"
source "$dir/RunAsRoot.bash"
source "$dir/UnattendedUpgradesTools.bash"

# Running as root
run_as_root

# Stops if the download or installation fails
set -e

# Defining variables
scriptUrl="https://linux.firefox.com/"
scriptDownloadPath="$(mktemp)"
channel="release"

# Downloading the script from the URL provided above
curl -fsSL --proto '=https' --tlsv1.3 -o "$scriptDownloadPath" "$scriptUrl"

# Running the downloaded script to install Firefox
sh $scriptDownloadPath --channel "$channel" --yes

# Configuring Unattended Upgrades to automatically update Firefox
add_origin_unattended_upgrades 'namespaces/moz-fx-productdelivery-pr-38b5/repositories/mozilla:mozilla'