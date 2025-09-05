# Proxmox VE Setup Automation

**🎯 Purpose**: Automate the complete setup of new Proxmox VE nodes using community-tested scripts and best practices. No more manual configuration of every new Proxmox server!

**🎓 Learning Goals**: 
- Automate complex system configuration with safety checks
- Handle hardware detection and conditional setup
- Understand Proxmox-specific configuration patterns
- Learn infrastructure-as-code for hypervisor management

## Playbooks in this directory

### Individual Setup Playbooks

#### `post-install.yml`
**Fix the annoying stuff first!** This playbook:
- Corrects package sources (removes enterprise repository requirements)
- Updates all packages to latest versions
- Removes the subscription nag dialog
- Uses the widely-trusted [community post-install script](https://community-scripts.github.io/ProxmoxVE/scripts?id=post-pve-install)

#### `microcode.yml`
**CPU stability improvements.** This playbook:
- Automatically detects Intel vs AMD processors
- Installs appropriate processor microcode packages
- Updates initramfs and prompts for reboot
- Uses the [community microcode script](https://community-scripts.github.io/ProxmoxVE/scripts?id=microcode)

#### `netdata.yml`
**Monitoring that actually works.** This playbook:
- Installs Netdata monitoring agent optimized for Proxmox
- Automatically connects to your Netdata Cloud account
- Configures Proxmox-specific metrics collection
- Uses the [community Netdata script](https://community-scripts.github.io/ProxmoxVE/scripts?id=netdata)

#### `kernel-clean.yml`
**Free up that precious boot space.** This playbook:
- Removes old kernel versions safely
- Keeps current kernel + one previous for safety
- Frees up space in /boot directory
- Uses the [community kernel cleanup script](https://community-scripts.github.io/ProxmoxVE/scripts?id=kernel-clean)

#### `iommu-pci-passthrough.yml`
**GPU passthrough made simple.** This playbook:
- **Automatically detects** boot manager (GRUB vs systemd-boot)
- **Automatically detects** processor vendor (Intel vs AMD)
- Configures IOMMU parameters correctly for your hardware
- Sets up VFIO modules for PCI device passthrough
- Includes NVIDIA-specific optimizations
- Handles all the kernel parameter complexity for you

#### `nvidia-setup.yml`
**GPU power for your containers.** This playbook:
- **Detects NVIDIA GPUs** automatically (skips if none found)
- Installs NVIDIA drivers and container runtime
- Configures LXC containers for GPU access
- **Creates a test LXC** to verify GPU passthrough works
- Test specs: 2 cores, 4GB RAM, 32GB storage
- Gracefully handles systems without NVIDIA hardware

### Master Orchestrator

#### `full-proxmox-setup.yml`
**The "Easy Button" for Proxmox setup.** This playbook:
- Runs all individual playbooks in the correct order
- Provides safety confirmations at each stage
- Allows you to enable/disable specific stages
- Handles reboots and dependencies between stages
- Perfect for completely automating new node setup

## Quick Start

### 🚀 Complete New Node Setup
```bash
# The full monty - set up everything
ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l pve01

# Customize which stages run by editing the vars in the playbook
ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l pve01 -e run_iommu_setup=true
```

### 🎯 Individual Components
```bash
# Just fix the basic annoying stuff
ansible-playbook playbooks/05-proxmox-setup/post-install.yml -l pve01

# Only set up GPU passthrough
ansible-playbook playbooks/05-proxmox-setup/nvidia-setup.yml -l pve01

# Just enable IOMMU for VM passthrough
ansible-playbook playbooks/05-proxmox-setup/iommu-pci-passthrough.yml -l pve01
```

### 🔧 Testing and Development
```bash
# Test what would happen without making changes
ansible-playbook playbooks/05-proxmox-setup/post-install.yml -l pve01 --check

# Run with extra verbosity for troubleshooting
ansible-playbook playbooks/05-proxmox-setup/nvidia-setup.yml -l pve01 -v
```

## Required Configuration

### Netdata Cloud Connection
To use the Netdata playbook, you need to set up your Netdata Cloud credentials:

1. **Get your claim information from Netdata Cloud:**
   - Go to Netdata Cloud → Your Space → Manage Space → Nodes tab
   - Copy the claim token and room ID from the connection script

2. **Add to your inventory** (`inventory/group_vars/proxmox.yml`):
```yaml
# Netdata Cloud connection
netdata_claim_token: "your-very-long-claim-token-here"
netdata_claim_rooms: "your-room-id-here"
```

### Hardware Detection Features

#### Automatic CPU Detection
- **Intel processors**: Adds `intel_iommu=on iommu=pt`
- **AMD processors**: Adds `amd_iommu=on iommu=pt` 
- **Boot manager detection**: Automatically configures GRUB or systemd-boot

#### Automatic GPU Detection
- **NVIDIA GPUs found**: Installs drivers and configures LXC access
- **No NVIDIA GPUs**: Gracefully skips with helpful message
- **Test LXC creation**: Verifies GPU passthrough actually works

## Safety Features

### Confirmation Prompts
Each playbook asks for confirmation before making significant changes:
- Shows what will be modified
- Warns about required reboots
- Allows cancellation at any stage

### Backup and Rollback
- **Configuration backups**: All config files backed up before changes
- **Progress logging**: Detailed logs in `/var/log/pve-*.log`
- **Incremental setup**: Each playbook can run independently

### Hardware Compatibility
- **Processor vendor detection**: Won't break AMD systems with Intel configs
- **Boot manager detection**: Works with both GRUB and systemd-boot
- **GPU detection**: Only configures NVIDIA if hardware is present

## Customization

### Full Setup Orchestrator
Edit the `vars` section in `full-proxmox-setup.yml`:
```yaml
vars:
  run_post_install: true      # Always recommended
  run_microcode: true         # Recommended for stability  
  run_netdata: true           # Great for monitoring
  run_kernel_clean: false     # Optional - frees disk space
  run_iommu_setup: false      # Enable if you need PCI passthrough
  run_nvidia_setup: true      # Auto-detects, safe to leave enabled
```

### NVIDIA Test LXC Specifications
Edit in `nvidia-setup.yml`:
```yaml
vars:
  test_lxc_id: "999"           # LXC container ID
  test_lxc_cores: 2            # CPU cores
  test_lxc_memory: 4096        # RAM in MB
  test_lxc_disk: "32G"         # Disk size
  create_test_lxc: true        # Set false to skip test container
```

## Troubleshooting

### Post-Install Issues
**Problem**: Script fails with repository errors  
**Solution**: Check internet connectivity and DNS resolution

### Microcode Issues  
**Problem**: Unknown processor vendor  
**Solution**: Check `ansible_processor[2]` fact, may need manual configuration

### Netdata Connection Issues
**Problem**: Node doesn't appear in Netdata Cloud  
**Solution**: 
1. Verify claim token and room ID are correct
2. Check firewall allows outbound HTTPS
3. Manually run: `netdata-claim.sh -token=YOUR_TOKEN -rooms=YOUR_ROOM`

### NVIDIA Issues
**Problem**: "No NVIDIA GPUs detected" but you have one  
**Solution**: 
1. Check `lspci | grep -i nvidia` manually
2. Ensure GPU is properly seated and powered
3. Check BIOS settings for PCIe configuration

**Problem**: LXC can't access GPU  
**Solution**:
1. Verify NVIDIA drivers work on host: `nvidia-smi`
2. Check device nodes exist: `ls /dev/nvidia*`
3. Verify LXC config has GPU mount entries

### IOMMU Issues
**Problem**: IOMMU not detected after reboot  
**Solution**:
1. Verify BIOS has VT-d/IOMMU enabled
2. Check kernel command line: `cat /proc/cmdline`
3. Look for IOMMU messages: `dmesg | grep -i iommu`

## Integration with Other Playbooks

### Recommended Setup Sequence
For a brand new Proxmox node:

1. **Basic system setup**:
   ```bash
   ansible-playbook playbooks/01-system-info/gather-facts.yml -l pve01
   ansible-playbook playbooks/02-package-management/update-packages.yml -l pve01
   ```

2. **Proxmox-specific setup**:
   ```bash
   ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l pve01
   ```

3. **Security hardening** (when available):
   ```bash
   ansible-playbook playbooks/05-security/ssh-hardening.yml -l pve01
   ```

### Automation Ideas
Create a "new Proxmox node" script:
```bash
#!/bin/bash
NODE=$1
echo "Setting up new Proxmox node: $NODE"

# Basic connectivity test
ansible-playbook playbooks/01-system-info/gather-facts.yml -l $NODE

# Update packages first
ansible-playbook playbooks/02-package-management/update-packages.yml -l $NODE

# Full Proxmox setup
ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l $NODE

echo "Proxmox node $NODE setup complete!"
```

## Advanced Usage

### Selective Execution with Tags
```bash
# Only run NVIDIA detection (no installation)
ansible-playbook playbooks/05-proxmox-setup/nvidia-setup.yml -l pve01 --tags detect

# Only install drivers, skip test LXC
ansible-playbook playbooks/05-proxmox-setup/nvidia-setup.yml -l pve01 --skip-tags test_lxc

# Only run IOMMU detection and configuration
ansible-playbook playbooks/05-proxmox-setup/iommu-pci-passthrough.yml -l pve01 --tags configure
```

### Logging and Monitoring
All playbooks create detailed logs:
- `/var/log/pve-post-install.log` - Post-install script results
- `/var/log/pve-microcode.log` - Microcode installation
- `/var/log/pve-netdata.log` - Netdata setup and claiming
- `/var/log/pve-kernel-clean.log` - Kernel cleanup results
- `/var/log/pve-iommu-config.log` - IOMMU configuration
- `/var/log/pve-nvidia-setup.log` - NVIDIA setup results

### Testing New Nodes
```bash
# Verify everything works after setup
ansible all -l pve01 -m ping  # Basic connectivity
ansible all -l pve01 -m shell -a "pveversion"  # Proxmox version
ansible all -l pve01 -m shell -a "nvidia-smi" # GPU status (if applicable)
```

This automation saves hours of manual configuration and ensures consistent, repeatable Proxmox node setup! 🚀