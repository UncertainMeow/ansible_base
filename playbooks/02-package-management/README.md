# Package Management

**🎯 Purpose**: Automate package updates and installations across different Linux distributions. No more manual `apt update && apt upgrade` or `yum update`!

**🎓 Learning Goals**: 
- Handle multiple Linux distributions in one playbook
- Understand package management automation
- Learn about handlers and conditional logic
- Practice using tags for selective execution

## Playbooks in this directory

### `update-packages.yml`
**The end of manual package updates!** This playbook:
- Updates package cache
- Upgrades all installed packages
- Handles Debian/Ubuntu (apt), CentOS/RHEL (yum), and Fedora/RHEL8+ (dnf)
- Checks for kernel updates requiring reboot
- Provides detailed update summaries

### `install-common-packages.yml`
**Standardize your server toolkit.** This playbook installs:
- **Essential utilities**: htop, tree, curl, wget, vim, screen, tmux
- **Development tools**: git, build tools, Python pip
- **Network tools**: dig, traceroute, tcpdump, nmap, netcat
- **Monitoring tools**: iotop, nethogs, ncdu, sysstat
- **Security tools**: fail2ban, firewall tools, rkhunter

## Quick Start

### Update All Packages
```bash
# Update all servers (recommended to run weekly)
ansible-playbook playbooks/02-package-management/update-packages.yml

# Update only Debian/Ubuntu servers
ansible-playbook playbooks/02-package-management/update-packages.yml -l debian

# Check what updates are available (dry run)
ansible-playbook playbooks/02-package-management/update-packages.yml --check
```

### Install Common Tools
```bash
# Install essential tools on all servers
ansible-playbook playbooks/02-package-management/install-common-packages.yml

# Install only basic utilities
ansible-playbook playbooks/02-package-management/install-common-packages.yml --tags essential

# Install everything except security tools
ansible-playbook playbooks/02-package-management/install-common-packages.yml --skip-tags security
```

## Multi-Distribution Support

Both playbooks automatically detect and handle:

| Distribution | Package Manager | Supported Versions |
|--------------|----------------|-------------------|
| Ubuntu       | apt            | All LTS versions  |
| Debian       | apt            | 10, 11, 12       |
| CentOS       | yum/dnf        | 7, 8, 9          |
| RHEL         | yum/dnf        | 7, 8, 9          |
| Rocky Linux  | dnf            | 8, 9             |
| AlmaLinux    | dnf            | 8, 9             |
| Fedora       | dnf            | Recent versions   |

## Usage Patterns

### 🔄 Regular Maintenance (Weekly)
```bash
# Your new weekly maintenance routine
ansible-playbook playbooks/02-package-management/update-packages.yml
```

Replace this manual process:
```bash
# OLD WAY (don't do this anymore!)
ssh server1 "sudo apt update && sudo apt upgrade -y"
ssh server2 "sudo apt update && sudo apt upgrade -y" 
ssh server3 "sudo yum update -y"
# ... repeat for every server 😴
```

### 🆕 New Server Setup
```bash
# Set up a new server with standard tools
ansible-playbook playbooks/02-package-management/install-common-packages.yml -l new-server
```

### 🎯 Selective Installation
```bash
# Only install development tools
ansible-playbook playbooks/02-package-management/install-common-packages.yml --tags development

# Install everything except security tools (maybe you handle security differently)
ansible-playbook playbooks/02-package-management/install-common-packages.yml --skip-tags security
```

## Advanced Options

### Update Packages with Auto-Reboot
```bash
# Enable automatic reboot if kernel updates require it
ansible-playbook playbooks/02-package-management/update-packages.yml -e auto_reboot=true
```

### Custom Package Lists
Add to your inventory (`inventory/group_vars/all.yml`):
```yaml
# Additional packages to install on all servers
additional_packages:
  - neofetch
  - bat
  - fd-find
```

### Security-Only Updates (CentOS/RHEL)
```bash
# Only install security updates
ansible-playbook playbooks/02-package-management/update-packages.yml -e centos_security_only=true
```

## Available Tags

### update-packages.yml
- `packages` - All package operations
- `debian` - Debian/Ubuntu specific tasks
- `ubuntu` - Ubuntu specific tasks  
- `centos` - CentOS specific tasks
- `rhel` - RHEL specific tasks
- `fedora` - Fedora specific tasks
- `rocky` - Rocky Linux specific tasks
- `alma` - AlmaLinux specific tasks

### install-common-packages.yml
- `essential` - Basic system utilities
- `development` - Development tools and libraries
- `network` - Network diagnostic tools
- `monitoring` - System monitoring tools
- `security` - Security and firewall tools
- `custom` - Additional packages from inventory
- `packages` - All package installation tasks
- `verify` - Post-installation verification
- `configuration` - Configuration changes
- `services` - Service management

## Customization

### Control Installation Categories
Edit the playbook variables:
```yaml
vars:
  install_essential: true      # Basic system utilities
  install_development: false   # Skip development tools
  install_network: true       # Network diagnostic tools
  install_monitoring: true    # System monitoring tools
  install_security: true      # Basic security tools
```

### Add Custom Packages by Distribution
In your inventory group variables:
```yaml
# inventory/group_vars/debian.yml
additional_packages:
  - htop-dev
  - custom-monitoring-agent

# inventory/group_vars/centos.yml  
additional_packages:
  - epel-release
  - custom-enterprise-tool
```

## Safety Features

### Disk Space Checks
Both playbooks check available disk space before proceeding:
- Updates require 1GB+ free space
- Installations require 2GB+ free space

### Lock File Detection
The update playbook waits for other package managers to finish before proceeding.

### Reboot Handling
The update playbook can detect when reboots are needed but doesn't reboot unless you explicitly enable `auto_reboot: true`.

## Troubleshooting

### "Package not found" errors
Some packages have different names across distributions. Check the package lists in the playbook and adjust for your specific needs.

### Repository errors
If you get repository errors:
1. Run the update playbook first to refresh package caches
2. Check if you need to enable additional repositories (EPEL for CentOS, etc.)

### Permission errors
Both playbooks require `become: true` (sudo access). Ensure your Ansible user has sudo privileges.

### Network timeouts
If packages fail to download:
- Check internet connectivity on target servers
- Consider increasing timeout values in the playbook
- Run during off-peak hours for large updates

## Integration with Other Playbooks

### Recommended Order
1. **First**: `01-system-info/gather-facts.yml` (test connectivity)
2. **Second**: `02-package-management/update-packages.yml` (get current)
3. **Third**: `02-package-management/install-common-packages.yml` (standardize)
4. **Fourth**: `03-docker/install-docker.yml` (add Docker)
5. **Fifth**: `05-security/ssh-hardening.yml` (secure the server)

### Automation Ideas
```bash
# Create a "new server" setup script
ansible-playbook playbooks/02-package-management/update-packages.yml -l new-server
ansible-playbook playbooks/02-package-management/install-common-packages.yml -l new-server  
ansible-playbook playbooks/04-user-management/create-user.yml -l new-server
ansible-playbook playbooks/05-security/ssh-hardening.yml -l new-server
```

## Monitoring Package Updates

### Log Updates
```bash
# Log package updates for audit trail
ansible-playbook playbooks/02-package-management/update-packages.yml 2>&1 | tee package-updates-$(date +%Y%m%d).log
```

### Check Update History
```bash
# See what was updated on a server
ansible all -m shell -a "tail /var/log/apt/history.log" -l debian-servers
ansible all -m shell -a "tail /var/log/yum.log" -l centos-servers
```

This is where your automation journey really begins - no more manual package management! 🚀