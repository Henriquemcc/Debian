#!/bin/bash
# Library of functions to configure udisks2 (to be used with 'source').

# Udisks2 configuration file (can be overridden before sourcing, e.g. for tests)
udisks_conf_dir="${udisks_conf_dir:-/etc/udisks2}"
udisks_conf_file="${udisks_conf_file:-$udisks_conf_dir/mount_options.conf}"

# Sets 'key=value' inside the [defaults] section of the udisks2 configuration file.
#  - If the key already exists in [defaults], its line is replaced;
#  - else it is added at the end of the [defaults] section;
#  - else the [defaults] section is created with the key.
# Keys in other sections (e.g. [/dev/disk/by-uuid/...]) are never touched.
function set_udisks_option() {
  local key="$1"
  local value="$2"
  local tmp_file

  if [ -z "$key" ] || [ -z "$value" ]; then
    echo "Usage: set_udisks_option <key> <value>" >&2
    return 2
  fi

  mkdir -p "$(dirname "$udisks_conf_file")"
  touch "$udisks_conf_file"
  tmp_file=$(mktemp) || return 1

  awk -v key="$key" -v value="$value" '
    function emit() { print key "=" value; done = 1 }

    # Section header: close [defaults] (adding the key if still missing)
    /^[[:space:]]*\[/ {
      if (in_defaults && !done) emit()
      in_defaults = ($0 ~ /^[[:space:]]*\[defaults\][[:space:]]*$/)
      if (in_defaults) seen_defaults = 1
      print
      next
    }

    # Existing (uncommented) key inside [defaults]: replace it
    in_defaults && !done && $0 ~ ("^[[:space:]]*" key "=") { emit(); next }

    { print }

    END {
      if (!done) {
        if (!seen_defaults) print "\n[defaults]"
        emit()
      }
    }
  ' "$udisks_conf_file" > "$tmp_file" || { rm -f "$tmp_file"; return 1; }

  # 'cat >' (instead of mv) keeps the original file permissions and owner
  cat "$tmp_file" > "$udisks_conf_file"
  rm -f "$tmp_file"
}

# Sets the driver udisks2 uses to mount exFAT volumes ('exfat_drivers' line).
# Parameter: driver name, e.g. "exfat" (kernel) or "exfat-fuse" (FUSE)
function set_udisks_exfat_driver() {
  set_udisks_option "exfat_drivers" "$1"
}

# Sets the driver udisks2 uses to mount NTFS volumes ('ntfs_drivers' line).
# Parameter: driver name, e.g. "ntfs3" or "ntfs"
function set_udisks_ntfs_driver() {
  set_udisks_option "ntfs_drivers" "$1"
}
