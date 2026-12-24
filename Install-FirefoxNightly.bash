#!/bin/bash

# Importing function run_as_root
source RunAsRoot.bash

# Running as root
run_as_root

# Defining variables
scriptUrl="https://linux.firefox.com/"
scriptDownloadPath="/tmp/firefox-install.sh"
channel="nightly"

# Creating a directory for storing the script
mkdir -p $(dirname $scriptDownloadPath)

# Downloading the script from the URL provided above
curl -o "$scriptDownloadPath" --proto '=https' --tlsv1.3 "$scriptUrl"

# Running the downloaded script to install Firefox
sh $scriptDownloadPath --channel "$channel" --yes