#!/bin/bash

# Importing functions run_as_root, get_os_type, apt_install, kernel_gte and enable_kernel_module
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$script_dir/RunAsRoot.bash"
source "$script_dir/OsInfo.bash"
source "$script_dir/AptTools.bash"
source "$script_dir/KernelTools.bash"
source "$script_dir/UdisksTools.bash"

# Running as root
run_as_root "$@"

# Minimum kernel versions for each driver
ntfs_driver_min_kernel="7.1"   # new in-kernel "ntfs" driver
ntfs3_driver_min_kernel="5.15" # "ntfs3" driver (merged in Linux 5.15)

# Udisks2 configuration file
udisks_conf_dir="/etc/udisks2"
udisks_conf_file="$udisks_conf_dir/mount_options.conf"

# Returns 0 if the ntfs3 module is available (built-in or as a module)
function is_ntfs3_available() {
  local kernel_config_path="/boot/config-$(uname -r)"

  if [ -f "$kernel_config_path" ] && grep -Eq '^CONFIG_NTFS3_FS=[my]' "$kernel_config_path"; then
    return 0
  fi

  modinfo ntfs3 &>/dev/null
}

# Installs ntfs-3g (only Debian-based systems are supported)
function install_ntfs_3g() {
  case "$(get_os_type)" in
    debian|ubuntu|linuxmint|pop)
      apt_install ntfs-3g
      ;;
    *)
      echo "Unsupported distribution for automatic installation. Please install ntfs-3g manually."
      return 1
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
  if install_ntfs_3g; then
    set_udisks_ntfs_driver "ntfs"
    echo "Using the 'ntfs-3g' driver."
  fi
fi
