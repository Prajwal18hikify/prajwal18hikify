# server_hardener.sh

A Bash script that audits a Linux server's security and can fix problems.

## The 4 checks
1. SSH root login is not allowed
2. SSH password login is off
3. ufw firewall is active
4. No world-writable files in /etc

## How to run
Audit only (changes nothing):
    sudo bash server_hardener.sh

Audit and offer fixes:
    sudo bash server_hardener.sh --fix

## Warning
Test --fix on a copy of the SSH config first, not the real one.