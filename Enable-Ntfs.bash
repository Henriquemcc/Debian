#!/bin/bash

# Importing functions run_as_root, get_os_type and install_rpm_package
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "RunAsRoot.bash"
source "$script_dir/OsInfo.bash"
source "$script_dir/AptTools.bash"

# Running as root
run_as_root "$@"

# Minimum kernel versions for each driver
ntfs_driver_min_kernel="7.1"   # new in-kernel "ntfs" driver
ntfs3_driver_min_kernel="5.15" # "ntfs3" driver (merged in Linux 5.15)

# Udisks2 configuration file
udisks_conf_dir="/etc/udisks2"
udisks_conf_file="$udisks_conf_dir/mount_options.conf"

# Returns 0 if the current kernel version is >= the version given as parameter
function kernel_gte() {
  local required_version="$1"
  local current_version

  # Get current kernel version (only the numeric part, no suffix)
  current_version=$(uname -r | sed -E 's/^([0-9]+(\.[0-9]+)*).*/\1/')

  [ "$(printf '%s\n%s\n' "$required_version" "$current_version" | sort -V | head -n1)" = "$required_version" ]
}

# Returns 0 if the ntfs3 module is available (built-in or as a module)
function is_ntfs3_available() {
  local kernel_config_path="/boot/config-$(uname -r)"

  if [ -f "$kernel_config_path" ] && grep -Eq '^CONFIG_NTFS3_FS=[my]' "$kernel_config_path"; then
    return 0
  fi

  modinfo ntfs3 &>/dev/null
}

# Sets the 'ntfs_drivers' line in the udisks2 configuration file
function set_udisks_ntfs_driver() {
  local driver="$1"

  mkdir -p "$udisks_conf_dir"
  touch "$udisks_conf_file"

  if grep -q '^[[:space:]]*ntfs_drivers=' "$udisks_conf_file"; then
    # Line already exists: replace it
    sed -i -E "s|^[[:space:]]*ntfs_drivers=.*|ntfs_drivers=${driver}|" "$udisks_conf_file"
  elif grep -q '^\[defaults\]' "$udisks_conf_file"; then
    # Section exists but the line doesn't: add it right after [defaults]
    sed -i "/^\[defaults\]/a ntfs_drivers=${driver}" "$udisks_conf_file"
  else
    # Neither exists: create the section with the line
    printf '\n[defaults]\nntfs_drivers=%s\n' "$driver" >> "$udisks_conf_file"
  fi
}

# Makes a kernel module load at boot and loads it now
function enable_kernel_module() {
  local module="$1"
  local load_modules_folder="/etc/modules-load.d"

  mkdir -p "$load_modules_folder"
  echo "$module" > "$load_modules_folder/$module.conf"
  modprobe "$module" || echo "Warning: could not load module '$module' right now."
}

# Installs ntfs-3g (only DEB-based systems are supported)
function install_ntfs_3g() {
  case "$(get_os_type)" in
    debian|ubuntu|linuxmint|pop)
      apt_install ntfs-3g
      ;;
    *)
      echo "Unsupported distribution for automatic installation. Please install ntfs-3g manually."
      ;;
  esac
}

# Choosing the driver
if kernel_gte "$ntfs_driver_min_kernel"; then
  # Kernel >= 7.1: new in-kernel ntfs driver
  enable_kernel_module ntfs
  set_udisks_ntfs_driver "ntfs"
  echo "Using the in-kernel 'ntfs' driver."

elif kernel_gte "$ntfs3_driver_min_kernel" && is_ntfs3_available; then
  # Kernel >= 5.15: ntfs3 driver
  enable_kernel_module ntfs3
  set_udisks_ntfs_driver "ntfs3"
  echo "Using the 'ntfs3' driver."

else
  # Older kernels (or no ntfs3 support): ntfs-3g (FUSE).
  # In udisks2 it is selected through the 'ntfs' name (mount.ntfs -> ntfs-3g).
  install_ntfs_3g
  set_udisks_ntfs_driver "ntfs"
  echo "Using the 'ntfs-3g' driver."
fi
