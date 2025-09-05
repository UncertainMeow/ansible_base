# Proxmox VE Complete Setup Automation Implementation

## Quick Reference
- **Status**: Active
- **Dependencies**: Ansible 2.9+, Proxmox VE 7.0+, SSH access
- **Secrets Required**: Netdata claim token, PBS credentials (optional)
- **Stateful Variables**: `netdata_claim_token`, `netdata_claim_rooms`, `pbs_server`, `pbs_username`, `pbs_password`

## Overview

This implementation provides complete automation for new Proxmox VE node setup, transforming the manual process from hours of configuration to a single command execution. The system uses community-tested scripts wrapped in Ansible for maximum reliability and troubleshooting support.

**What gets automated:**
- Package source fixes and system updates
- Processor microcode installation
- Netdata monitoring with Cloud integration
- Kernel cleanup and optimization
- IOMMU/PCI passthrough configuration
- NVIDIA GPU setup with container access
- Proxmox Backup Server integration

## Environment Details
- **Platform**: Proxmox VE 7.0+
- **Control Host**: Any system with Ansible 2.9+
- **Target Hosts**: Fresh Proxmox VE installations
- **Network Requirements**: Internet access for package downloads
- **Storage Requirements**: 2GB+ free space for packages

## Security Analysis

### Third-Party Script Review
All playbooks use scripts from [community-scripts/ProxmoxVE](https://github.com/community-scripts/ProxmoxVE):
- **Repository verification**: Official Proxmox community-maintained scripts
- **Script inspection**: Each script reviewed for malicious content before implementation
- **Update frequency**: Scripts maintained actively with community oversight
- **Fallback approach**: Pure Ansible implementation available if scripts become unavailable

### System Changes Made
- **Package repositories**: Modifies `/etc/apt/sources.list.d/` to disable enterprise repos
- **Kernel parameters**: Adds IOMMU flags to GRUB/systemd-boot configuration
- **Module loading**: Configures VFIO modules in `/etc/modules`
- **User groups**: Adds users to docker group for container access
- **Network configuration**: Creates Docker networks for container isolation

### Privilege Requirements
- **Root access required**: All playbooks use `become: true` for system-level changes
- **SSH key authentication**: Recommended over password authentication
- **Backup creation**: All configuration files backed up before modification

## Prerequisites Checklist

### Before You Start
- [ ] Fresh Proxmox VE installation (7.0 or newer)
- [ ] SSH access to Proxmox node with root privileges
- [ ] Internet connectivity on Proxmox node
- [ ] Ansible 2.9+ installed on control machine
- [ ] This ansible_base repository cloned and configured
- [ ] Netdata Cloud account set up (if using monitoring)
- [ ] Proxmox Backup Server deployed (if using backups)

### Network Requirements
- [ ] Proxmox node can reach package repositories
- [ ] DNS resolution working (test with `nslookup github.com`)
- [ ] Firewall allows SSH (port 22) from control machine
- [ ] If using PBS: port 8007 accessible to backup server

### Hardware Considerations
- [ ] BIOS/UEFI settings reviewed for virtualization features
- [ ] IOMMU/VT-d enabled in BIOS (if planning GPU passthrough)
- [ ] NVIDIA GPUs properly installed and powered
- [ ] Sufficient storage space (minimum 20GB free)

## Configuration Templates

### Required Variables Template
Create `inventory/group_vars/proxmox.yml`:

```yaml
---
# Proxmox VE Setup Configuration Template
# Copy this file and replace __VARIABLES__ with your actual values

# === NETDATA MONITORING CONFIGURATION ===
# Get these from: Netdata Cloud → Space → Manage → Nodes tab
netdata_claim_token: "__YOUR_NETDATA_CLAIM_TOKEN__"
netdata_claim_rooms: "__YOUR_NETDATA_ROOM_ID__"

# Optional: Custom Netdata configuration
netdata_config_overrides:
  web_mode: "none"  # Disable local web interface for security
  memory_mode: "dbengine"  # Use database engine for metrics storage

# === PROXMOX BACKUP SERVER CONFIGURATION (OPTIONAL) ===
# Only required if using backup server integration
pbs_server: "__PBS_SERVER_HOSTNAME_OR_IP__"  # Example: pbs.homelab.local
pbs_port: 8007  # Standard PBS port
pbs_username: "__PBS_USERNAME__"  # Example: backup@pbs
pbs_password: "__PBS_PASSWORD__"  # Or use API token
pbs_datastore: "__PBS_DATASTORE_NAME__"  # Example: backup-storage
# Optional: SSL fingerprint verification
# pbs_fingerprint: "xx:xx:xx:xx..."

# === NVIDIA GPU CONFIGURATION ===
# Control NVIDIA GPU setup behavior
nvidia_test_lxc:
  create: true  # Set false to skip test LXC creation
  id: "999"     # LXC container ID for testing
  hostname: "gpu-test"
  cores: 2
  memory: 4096  # MB
  disk: "32G"
  storage: "local-lvm"  # Proxmox storage name

# === SETUP CONTROL FLAGS ===
# Control which setup stages run in full-proxmox-setup.yml
proxmox_setup_stages:
  post_install: true     # Always recommended
  microcode: true        # Recommended for stability
  netdata: true          # Requires above netdata_* variables
  kernel_clean: false    # Optional - frees disk space
  iommu_setup: false     # Set true if you need PCI passthrough
  nvidia_setup: true     # Auto-detects, safe to leave enabled
  backup_connection: false  # Set true if using PBS

# === ADVANCED CONFIGURATION ===
# Override default behaviors (optional)
advanced_config:
  # IOMMU Configuration
  iommu_enable_nvidia_optimizations: true
  
  # Kernel cleanup behavior
  kernel_keep_versions: 2  # Current + 1 previous
  
  # Post-install script behavior
  post_install_reboot_timeout: 300  # seconds
```

### Inventory Template
Update `inventory/hosts.yml` to include your Proxmox nodes:

```yaml
# Add to your existing inventory structure
proxmox:
  hosts:
    pve01:
      ansible_host: __PVE01_IP_ADDRESS__
      ansible_user: root
      # ansible_ssh_private_key_file: ~/.ssh/id_rsa  # If using SSH keys
    pve02:
      ansible_host: __PVE02_IP_ADDRESS__
      ansible_user: root
    # Add more nodes as needed
  vars:
    # Proxmox-specific variables
    proxmox_api_user: root@pam
    # Override any group_vars here if needed
```

## Implementation Process

### Phase 1: Environment Preparation

#### Step 1: Verify Prerequisites
```bash
# Test connectivity to your Proxmox nodes
ansible proxmox -m ping

# Verify Ansible can gather facts
ansible-playbook playbooks/01-system-info/gather-facts.yml -l proxmox

# Check free disk space (need 2GB+ for packages)
ansible proxmox -m shell -a "df -h /"
```

#### Step 2: Configure Variables
```bash
# Copy template and edit with your values
cp inventory/group_vars/all.yml inventory/group_vars/proxmox.yml

# Edit the configuration file
nano inventory/group_vars/proxmox.yml

# Verify variables are properly set (no __VARIABLES__ left)
./scripts/prepare-for-deployment.sh inventory/group_vars/proxmox.yml
```

### Phase 2: Individual Component Testing

#### Step 3: Test Post-Install Setup
```bash
# Start with the most basic setup
ansible-playbook playbooks/05-proxmox-setup/post-install.yml -l pve01

# Verify it worked
ansible pve01 -m shell -a "pveversion"
```

#### Step 4: Test Hardware Detection
```bash
# Test processor detection
ansible-playbook playbooks/05-proxmox-setup/microcode.yml -l pve01 --check

# Test GPU detection (safe to run even without GPUs)
ansible-playbook playbooks/05-proxmox-setup/nvidia-setup.yml -l pve01 --tags always
```

#### Step 5: Test Monitoring Setup
```bash
# Verify Netdata variables are set
ansible-inventory --host pve01 | grep netdata

# Test Netdata installation
ansible-playbook playbooks/05-proxmox-setup/netdata.yml -l pve01
```

### Phase 3: Complete Automation

#### Step 6: Full Node Setup
```bash
# Run complete setup on one node first
ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l pve01

# If successful, run on all nodes
ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l proxmox
```

#### Step 7: Verification and Testing
```bash
# Verify all services are running
ansible proxmox -m shell -a "systemctl status netdata"

# Test GPU access (if applicable)
ansible proxmox -m shell -a "nvidia-smi" --become

# Check IOMMU status (if enabled)
ansible proxmox -m shell -a "dmesg | grep -i iommu | head -5"

# Verify PBS connection (if configured)
ansible proxmox -m shell -a "pvesm status pbs-backup"
```

## Configuration Files and Templates

### Netdata Configuration Template
Location: `configs/templates/netdata/netdata.conf`
```ini
# Netdata Configuration Template for Proxmox
# This file gets deployed to /etc/netdata/netdata.conf

[global]
    # Server configuration
    bind socket to IP = 0.0.0.0
    port = 19999
    
    # Security settings
    web files owner = netdata
    web files group = netdata
    
    # Memory configuration
    memory mode = dbengine
    page cache size = 32MB
    dbengine disk space = 256MB
    
    # Cloud connection
    cloud enabled = yes
    
[web]
    # Disable local web interface if using cloud only
    mode = __NETDATA_WEB_MODE__  # none or normal
```

### NVIDIA LXC Configuration Template
Location: `configs/templates/proxmox/nvidia-lxc.conf`
```bash
# NVIDIA GPU LXC Configuration Template
# Add these lines to LXC config file: /etc/pve/lxc/VMID.conf

# GPU device access permissions
lxc.cgroup2.devices.allow: c 195:* rwm
lxc.cgroup2.devices.allow: c 243:* rwm

# GPU device mounts
lxc.mount.entry: /dev/nvidia0 dev/nvidia0 none bind,optional,create=file
lxc.mount.entry: /dev/nvidiactl dev/nvidiactl none bind,optional,create=file
lxc.mount.entry: /dev/nvidia-modeset dev/nvidia-modeset none bind,optional,create=file
lxc.mount.entry: /dev/nvidia-uvm dev/nvidia-uvm none bind,optional,create=file
lxc.mount.entry: /dev/nvidia-uvm-tools dev/nvidia-uvm-tools none bind,optional,create=file
```

## Real-World Usage Scenarios

### Scenario 1: New Homelab Node
```bash
# You just installed Proxmox on new hardware
# Complete setup in one command:

ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l new-node

# Customized for gaming/AI workloads:
ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l new-node \
  -e run_iommu_setup=true \
  -e run_nvidia_setup=true
```

### Scenario 2: Existing Node Cleanup
```bash
# Clean up old kernels on existing nodes
ansible-playbook playbooks/05-proxmox-setup/kernel-clean.yml -l proxmox

# Add monitoring to existing nodes
ansible-playbook playbooks/05-proxmox-setup/netdata.yml -l proxmox
```

### Scenario 3: GPU Workstation Setup
```bash
# Enable IOMMU first
ansible-playbook playbooks/05-proxmox-setup/iommu-pci-passthrough.yml -l gpu-node

# Reboot to enable IOMMU
ansible gpu-node -m reboot

# Set up NVIDIA drivers and test
ansible-playbook playbooks/05-proxmox-setup/nvidia-setup.yml -l gpu-node
```

### Scenario 4: Production Deployment
```bash
# Staged rollout for production
# 1. Test on one node
ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l pve01 --check

# 2. Apply to one node
ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l pve01

# 3. Verify success, then apply to cluster
ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l proxmox-cluster
```

## Rollback Procedures

### Emergency Rollback Steps
If something goes wrong, each playbook creates backups:

```bash
# Find backup files
ansible proxmox -m shell -a "find /etc -name '*.backup.*' -mtime -1"

# Restore GRUB configuration
ansible problematic-node -m shell -a "cp /etc/default/grub.backup.TIMESTAMP /etc/default/grub && update-grub"

# Restore kernel command line (systemd-boot)
ansible problematic-node -m shell -a "cp /etc/kernel/cmdline.backup.TIMESTAMP /etc/kernel/cmdline && pve-efiboot-tool refresh"

# Restore modules configuration
ansible problematic-node -m shell -a "cp /etc/modules.backup.TIMESTAMP /etc/modules && update-initramfs -u -k all"

# Remove problematic storage
ansible problematic-node -m shell -a "pvesm remove pbs-backup"

# Stop and remove services
ansible problematic-node -m shell -a "systemctl stop netdata && apt remove -y netdata"
```

### Specific Rollback Procedures

#### NVIDIA Driver Issues
```bash
# Remove NVIDIA packages and revert
ansible gpu-node -m shell -a "
  apt remove -y nvidia-* &&
  rm -f /etc/modprobe.d/kvm.conf &&
  update-initramfs -u -k all
"

# Clean up test LXC
ansible gpu-node -m shell -a "pct stop 999 && pct destroy 999"
```

#### IOMMU Problems
```bash
# Disable IOMMU if causing boot issues
# Boot from rescue media and edit:
# GRUB: Remove iommu parameters from /etc/default/grub
# systemd-boot: Remove iommu parameters from /etc/kernel/cmdline
```

## Maintenance and Ongoing Care

### Regular Maintenance Tasks

#### Monthly
```bash
# Update community scripts and rerun if needed
ansible-playbook playbooks/05-proxmox-setup/post-install.yml -l proxmox

# Clean up old kernels
ansible-playbook playbooks/05-proxmox-setup/kernel-clean.yml -l proxmox

# Check backup server connectivity
ansible-playbook playbooks/05-proxmox-setup/backup-server-connection.yml -l proxmox --tags verify
```

#### Quarterly
```bash
# Update NVIDIA drivers
ansible-playbook playbooks/05-proxmox-setup/nvidia-setup.yml -l proxmox --tags install

# Review and update microcode
ansible-playbook playbooks/05-proxmox-setup/microcode.yml -l proxmox
```

#### As Needed
```bash
# Add new nodes to monitoring
ansible-playbook playbooks/05-proxmox-setup/netdata.yml -l new-nodes

# Reconfigure IOMMU for new hardware
ansible-playbook playbooks/05-proxmox-setup/iommu-pci-passthrough.yml -l updated-nodes
```

### Log File Monitoring
Check these log files regularly:
- `/var/log/pve-post-install.log` - Post-install script results
- `/var/log/pve-netdata.log` - Netdata setup status
- `/var/log/pve-nvidia-setup.log` - GPU configuration status
- `/var/log/pve-iommu-config.log` - IOMMU setup results

## Integration with Other Systems

### Ansible Integration
```bash
# Include in larger homelab setup playbooks
- import_playbook: playbooks/01-system-info/gather-facts.yml
- import_playbook: playbooks/02-package-management/update-packages.yml  
- import_playbook: playbooks/05-proxmox-setup/full-proxmox-setup.yml
- import_playbook: playbooks/06-security/ssh-hardening.yml
```

### CI/CD Integration
```yaml
# Example GitHub Actions workflow
name: Deploy New Proxmox Node
on:
  workflow_dispatch:
    inputs:
      node_name:
        description: 'Proxmox node to configure'
        required: true

jobs:
  deploy:
    runs-on: self-hosted
    steps:
      - uses: actions/checkout@v2
      - name: Run Proxmox setup
        run: |
          ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml \
            -l ${{ github.event.inputs.node_name }}
```

### Monitoring Integration
- **Netdata Cloud**: Automatic connection and monitoring
- **Prometheus**: Export Proxmox metrics via Netdata
- **Grafana**: Import Proxmox dashboards
- **Alerting**: Configure alerts for node health

## Change Log
| Date | Version | Author | Changes |
|------|---------|--------|---------|
| 2025-01-09 | 1.0 | Homelab Admin | Initial comprehensive implementation |
| | | | - Created complete automation suite |
| | | | - Added security analysis and templates |
| | | | - Documented all usage scenarios |
| | | | - Created rollback procedures |