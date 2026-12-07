#!/usr/bin/env bash
# server_hardener.sh - audit a Linux server for 4 common weaknesses.
# Usage:  ./server_hardener.sh            (audit only, changes nothing)
#         sudo ./server_hardener.sh --fix (asks y/N before every fix)
# Use --fix only on a test machine (WSL or a spare VM).

PASS=0
FAIL=0
FIXED=0
FIX=0
SSHD=${SSHD:-/etc/ssh/sshd_config}
[ "$1" = "--fix" ] && FIX=1

if [ "$FIX" -eq 1 ] && [ "$(id -u)" -ne 0 ]; then
  echo "--fix needs root. Run: sudo ./server_hardener.sh --fix"
  exit 2
fi

# result "PASS|FAIL" "SEVERITY" "what was checked" "why it matters"
result() {
  if [ "$1" = "PASS" ]; then
    echo "[PASS] $3"
    PASS=$((PASS + 1))
  else
    echo "[FAIL] [$2] $3 - $4"
    FAIL=$((FAIL + 1))
  fi
}

# offer_fix "what the fix does" function_name
offer_fix() {
  [ "$FIX" -eq 1 ] || return 0
  echo "   Fix: $1"
  read -r -p "   Apply this fix? [y/N] " ans
  if [ "$ans" = "y" ] || [ "$ans" = "Y" ]; then
    if "$2"; then
      echo "   Done."
      FIXED=$((FIXED + 1))
    else
      echo "   Fix FAILED. Nothing else was changed."
    fi
  else
    echo "   Skipped."
  fi
}

BACKUP_DONE=0
# one backup per run, so the ORIGINAL file is never overwritten
backup() {
  [ "$BACKUP_DONE" -eq 1 ] && return 0
  cp -p "$1" "$1.bak.$(date +%Y%m%d%H%M%S)" && BACKUP_DONE=1
}

# sshd uses the FIRST matching line in the file, so we read the first one
ssh_value() {
  grep -Ei "^[[:space:]]*$1[[:space:]]" "$SSHD" 2>/dev/null | head -1 | awk '{print tolower($2)}'
}

set_ssh_option() {   # set_ssh_option Name value
  backup "$SSHD" || return 1
  if grep -Eiq "^[[:space:]]*$1[[:space:]]" "$SSHD"; then
    sed -i -E "s/^[[:space:]]*$1[[:space:]].*/$1 $2/I" "$SSHD"
  else
    echo "$1 $2" >> "$SSHD"
  fi
}

fix_root_login()  { set_ssh_option PermitRootLogin no; }
fix_password_auth() { set_ssh_option PasswordAuthentication no; }
fix_ufw() { apt-get install -y ufw && ufw allow 22/tcp && ufw --force enable; }
fix_world_writable() { echo "$WW_ALL" | while read -r f; do [ -n "$f" ] && chmod o-w "$f"; done; }

echo "=== Server hardener: audit ==="

if [ ! -f "$SSHD" ]; then
  echo "[SKIP] $SSHD not found (SSH server not installed?)"
else
  if [ "$(ssh_value PermitRootLogin)" = "yes" ]; then
    result FAIL HIGH "SSH root login is allowed" "attackers target the root account"
    offer_fix "set PermitRootLogin no (backup is made first)" fix_root_login
  else
    result PASS - "SSH root login is not allowed"
  fi

  if [ "$(ssh_value PasswordAuthentication)" = "no" ]; then
    result PASS - "SSH password login is off (keys only)"
  else
    result FAIL MEDIUM "SSH password login is on" "passwords can be brute-forced; use keys"
    [ "$FIX" -eq 1 ] && echo "   WARNING: make sure SSH key login works first, or you can lock yourself out."
    offer_fix "set PasswordAuthentication no (backup is made first)" fix_password_auth
  fi
fi

if ! command -v ufw > /dev/null 2>&1; then
  result FAIL MEDIUM "ufw firewall is not installed" "no host firewall"
  offer_fix "install ufw, allow port 22, turn it on" fix_ufw
elif [ "$(id -u)" -ne 0 ]; then
  echo "[SKIP] ufw status needs root: run with sudo"
elif ufw status | grep -q "Status: active"; then
  result PASS - "ufw firewall is active"
else
  result FAIL HIGH "ufw firewall is installed but off" "all ports reachable"
  offer_fix "allow port 22, turn ufw on" fix_ufw
fi

WW_ALL=$(find /etc -xdev -type f -perm -0002 2>/dev/null)
if [ -z "$WW_ALL" ]; then
  result PASS - "No world-writable files in /etc"
else
  result FAIL HIGH "World-writable files in /etc" "anyone can edit them: $(echo "$WW_ALL" | head -5 | tr '\n' ' ')"
  offer_fix "remove world-write permission (chmod o-w) from these files" fix_world_writable
fi

echo "=== Done: $PASS passed, $FAIL failed, $FIXED fixed ==="
[ "$FIX" -eq 1 ] && [ "$FIXED" -gt 0 ] && echo "Run the script again to confirm. Reload SSH if you changed it: sudo systemctl reload ssh"
[ "$FAIL" -eq 0 ]