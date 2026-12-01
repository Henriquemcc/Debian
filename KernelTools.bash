#!/bin/bash
# Library Of functions to configure kernel modules (to be used with 'source').

# Returns 0 if the current kernel version is >= the version given as parameter
function kernel_gte() {
  local required_version="$1"
  local current_version

  # Get current kernel version (only the numeric part, no suffix)
  current_version=$(uname -r | sed -E 's/^([0-9]+(\.[0-9]+)*).*/\1/')

  [ "$(printf '%s\n%s\n' "$required_version" "$current_version" | sort -V | head -n1)" = "$required_version" ]
}

# Makes a kernel module load at boot and loads it now
function enable_kernel_module() {
  local module="$1"
  local load_modules_folder="/etc/modules-load.d"

  mkdir -p "$load_modules_folder"
  echo "$module" > "$load_modules_folder/$module.conf"
  modprobe "$module" || echo "Warning: could not load module '$module' right now."
}