# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Overview

This is an Ansible homelab automation repository designed for managing infrastructure across multiple Linux distributions. The structure follows Ansible best practices with organized playbooks, inventory management, and comprehensive configuration.

## Common Commands

### Core Ansible Commands
```bash
# Test connectivity to all hosts
ansible all -m ping

# Test connectivity to specific group
ansible docker_hosts -m ping

# Run playbook on all hosts
ansible-playbook playbooks/01-system-info/gather-facts.yml

# Run playbook on specific host
ansible-playbook playbooks/01-system-info/gather-facts.yml -l pve01

# Run playbook on specific group
ansible-playbook playbooks/02-package-management/update-packages.yml -l debian

# Check what changes would be made (dry run)
ansible-playbook playbooks/02-package-management/update-packages.yml --check

# Verbose output for debugging
ansible-playbook -v playbooks/01-system-info/gather-facts.yml

# Run specific tags only
ansible-playbook playbooks/01-system-info/gather-facts.yml --tags basic,network

# Skip specific tags
ansible-playbook playbooks/02-package-management/install-common-packages.yml --skip-tags security
```

### Testing and Development
```bash
# Validate playbook syntax
ansible-playbook --syntax-check playbooks/01-system-info/gather-facts.yml

# List all tasks that would be run
ansible-playbook --list-tasks playbooks/01-system-info/gather-facts.yml

# List all tags in playbook
ansible-playbook --list-tags playbooks/01-system-info/gather-facts.yml

# Test inventory configuration
ansible-inventory --list

# Test specific host configuration
ansible-inventory --host pve01
```

## Architecture and Structure

### Directory Organization
- `ansible.cfg` - Main Ansible configuration with homelab-optimized settings
- `inventory/` - Host definitions and group variables
  - `hosts.yml` - Main inventory file with server definitions
  - `group_vars/` - Variables applied to host groups
- `playbooks/` - Organized by functional area:
  - `01-system-info/` - Connectivity testing and system information gathering
  - `02-package-management/` - Package updates and installations
  - `03-docker/` - Docker and Docker Compose installation
  - `04-user-management/` - User creation and sudo configuration

### Multi-Distribution Support
The playbooks handle multiple Linux distributions automatically:
- **Debian/Ubuntu**: Uses apt package manager
- **CentOS/RHEL/Rocky/Alma**: Uses yum/dnf package manager  
- **Fedora**: Uses dnf package manager

### Configuration Philosophy
- **Security**: SSH hardening enabled, host key checking disabled for homelab convenience
- **Performance**: Pipelining enabled, fact caching configured, parallel execution (5 forks)
- **Logging**: All playbook runs logged to `./ansible.log`
- **Output**: YAML callback for readable output, task timing enabled

### Inventory Structure
Hosts are organized by:
- **Platform type**: `proxmox`, `debian`, `ubuntu`, `centos`
- **Service role**: `docker_hosts`, `web_servers`, `monitoring`
- **Infrastructure**: `routers`, `switches`

### Common Variables
Key variables defined in `inventory/group_vars/all.yml`:
- `admin_user`: Main administrative user configuration
- `docker_users`: Users to add to docker group
- `essential_packages`: Core packages for all systems
- `system_timezone`: Default timezone setting
- `ssh_config`: SSH hardening defaults

### Playbook Patterns
Each playbook directory follows consistent structure:
- Main playbook files (`.yml`)
- Comprehensive README with usage examples
- Tag-based task organization for selective execution
- Multi-distribution compatibility
- Detailed error handling and verification steps

### Recommended Execution Order
1. `01-system-info/gather-facts.yml` - Test connectivity and gather system info
2. `02-package-management/update-packages.yml` - Update all packages
3. `02-package-management/install-common-packages.yml` - Install standard tools
4. `03-docker/install-docker.yml` - Install Docker (if needed)
4. `04-user-management/create-user.yml` - Set up users
5. Security hardening playbooks (when available)

### Error Handling and Safety
- Disk space checks before major operations
- Lock file detection for package managers  
- Reboot handling (manual approval required by default)
- Backup and rollback considerations built into playbooks

This repository emphasizes automation best practices while maintaining safety and flexibility for homelab environments.