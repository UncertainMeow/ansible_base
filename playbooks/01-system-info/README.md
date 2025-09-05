# System Information Gathering

**🎯 Purpose**: This is your "first playbook" - it tests Ansible connectivity and gathers basic system information from your servers.

**🎓 Learning Goals**: 
- Test your Ansible setup
- Understand basic playbook structure
- Learn how Ansible facts work
- Get familiar with debug output

## Playbooks in this directory

### `gather-facts.yml`
Collects and displays comprehensive system information including:
- Basic system info (OS, hostname, uptime)
- Hardware specs (CPU, RAM, virtualization)
- Network configuration (IP, gateway, DNS)
- Storage information (disk usage)
- Security status (firewall, SSH)
- Running services status

## Quick Start

### 1. Test Single Server
```bash
# Test connection to one specific server
ansible-playbook playbooks/01-system-info/gather-facts.yml -l pve01
```

### 2. Test All Servers
```bash
# Test all servers in your inventory
ansible-playbook playbooks/01-system-info/gather-facts.yml
```

### 3. Test Server Group
```bash
# Test only Debian servers
ansible-playbook playbooks/01-system-info/gather-facts.yml -l debian

# Test only Docker hosts
ansible-playbook playbooks/01-system-info/gather-facts.yml -l docker_hosts
```

### 4. Verbose Output
```bash
# Get more detailed information
ansible-playbook -v playbooks/01-system-info/gather-facts.yml -l pve01
```

## Understanding the Output

The playbook displays information in organized sections:

- **BASIC SYSTEM INFO**: Hostname, OS, kernel, uptime
- **HARDWARE INFO**: CPU, RAM, virtualization type
- **NETWORK INFO**: IP address, gateway, DNS servers
- **STORAGE INFO**: Disk space on root filesystem
- **SECURITY INFO**: Firewall, SSH service status
- **PACKAGE MANAGER**: Detected package management system
- **KEY SERVICES STATUS**: Critical service states
- **SYSTEM SUMMARY**: Condensed overview

## Customizing the Playbook

You can control what information is displayed by editing the `vars` section:

```yaml
vars:
  show_basic_info: true      # Basic system information
  show_hardware_info: true   # CPU, RAM, etc.
  show_network_info: true    # IP, DNS, etc.
  show_storage_info: true    # Disk usage
  show_security_info: true   # Security services status
```

Set any to `false` to skip that section.

## Using Tags

Run only specific sections using tags:

```bash
# Only test connectivity
ansible-playbook playbooks/01-system-info/gather-facts.yml --tags connectivity

# Only show hardware info
ansible-playbook playbooks/01-system-info/gather-facts.yml --tags hardware

# Show summary only
ansible-playbook playbooks/01-system-info/gather-facts.yml --tags summary

# Show multiple sections
ansible-playbook playbooks/01-system-info/gather-facts.yml --tags "basic,network"
```

Available tags:
- `connectivity` - Ping test only
- `basic` - Basic system information
- `hardware` - Hardware specifications
- `network` - Network configuration
- `storage` - Storage/disk information
- `security` - Security service status
- `packages` - Package manager detection
- `services` - Service status checks
- `summary` - Final summary report
- `always` - Always runs (connectivity test + summary)

## Troubleshooting

### "Host unreachable" errors
1. Check the IP address in your inventory file
2. Ensure SSH is running on the target server
3. Verify SSH keys or password authentication
4. Test manual SSH connection first

### Permission errors
This playbook runs with `become: false`, so it doesn't need sudo access. If you get permission errors, check your SSH user configuration.

### Missing information
Some information might show as "Unknown" or "Not configured" if:
- The system doesn't have that feature
- Information isn't available to the current user
- The service isn't installed

### SSH key issues
If you get SSH authentication errors:
```bash
# Test SSH connectivity manually first
ssh username@server-ip

# Or use password authentication (not recommended for production)
ansible-playbook playbooks/01-system-info/gather-facts.yml -l pve01 --ask-pass
```

## What You Learn

Running this playbook teaches you:

1. **Ansible Basics**: How playbooks are structured and executed
2. **Inventory Usage**: How to target specific servers or groups
3. **Fact Gathering**: How Ansible automatically collects system information
4. **Debug Module**: How to display information during playbook runs
5. **Tags**: How to run specific parts of a playbook
6. **Variables**: How to control playbook behavior with variables

## Next Steps

Once this playbook runs successfully:

1. ✅ Your Ansible setup is working
2. 📊 You know your servers' current state
3. 🚀 Move on to `../02-package-management/` for package updates
4. 🐳 Then try `../03-docker/` for Docker installation
5. 🔒 Consider `../05-security/` for hardening your servers

## Advanced Usage

### Save output to file
```bash
# Save the output for documentation
ansible-playbook playbooks/01-system-info/gather-facts.yml > system-info-$(date +%Y%m%d).log
```

### Run against dynamic groups
```bash
# Only run against Ubuntu systems
ansible-playbook playbooks/01-system-info/gather-facts.yml -l ubuntu

# Only run against systems with Docker installed
ansible-playbook playbooks/01-system-info/gather-facts.yml -l docker_hosts
```

### Check before maintenance
Use this playbook before performing maintenance to document system state:
```bash
ansible-playbook playbooks/01-system-info/gather-facts.yml --tags summary > pre-maintenance-$(date +%Y%m%d).log
```