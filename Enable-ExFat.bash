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

# Minimum kernel version
exfat_driver_min_kernel="5.7" # mainline "exfat" driver (Samsung)

function is_exfat_available() {
  local kernel_config_path="/boot/config-$(uname -r)"

  if [ -f "$kernel_config_path" ] && grep -Eq '^CONFIG_EXFAT_FS=[my]' "$kernel_config_path"; then
    return 0
  fi

  modinfo exfat &>/dev/null
}

function install_fuse_exfat() {
  case "$(get_os_type)" in
    debian|ubuntu|linuxmint|pop)
      apt_install fuse-exfat
      ;;
    *)
      echo "Unsupported distribution for automatic installation. Please install fuse-exfat manually."
      return 1
      ;;
  esac
}

if kernel_gte "$exfat_driver_min_kernel" && is_exfat_available; then
  # Kernel >= 5.4: exfat driver
  enable_kernel_module exfat
  set_udisks_exfat_driver "exfat"
  echo "Using the 'exfat' driver."
else
  # Older kernels (or no exfat support): fuse-exfat
  if install_fuse_exfat; then
    set_udisks_exfat_driver "exfat-fuse"
    echo "Using the 'fuse-exfat' driver."
  fi
fi
