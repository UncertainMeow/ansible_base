# Proxmox Setup Automation - Troubleshooting & FAQ

## Quick Problem Resolution

### 🚨 Emergency Situations

#### Proxmox Node Won't Boot After Setup
**Symptoms**: Node hangs at boot, GRUB errors, kernel panic
```bash
# Boot from Proxmox rescue media or USB
# Mount the root filesystem and fix:

# For GRUB issues:
mount /dev/sdaX /mnt
chroot /mnt
cp /etc/default/grub.backup.* /etc/default/grub
update-grub
exit

# For systemd-boot issues:  
mount /dev/sdaX /mnt
cp /mnt/etc/kernel/cmdline.backup.* /mnt/etc/kernel/cmdline
```

#### Cannot SSH to Node After Reboot
**Symptoms**: SSH connection refused, network issues
```bash
# Connect via Proxmox console (web UI or local)
systemctl status ssh
systemctl status networking

# Check if IOMMU caused network issues
dmesg | grep -i iommu | grep -i error
```

#### GPU Passthrough Broke VM/LXC Creation
**Symptoms**: Cannot create containers, VFIO errors
```bash
# Disable VFIO temporarily
rmmod vfio_pci vfio_iommu_type1 vfio
# Edit /etc/modules and comment out VFIO lines
# Reboot to restore normal operation
```

## Common Issues by Playbook

### Post-Install Setup Issues

#### Issue: "Could not download post-install script"
**Error**: `curl: (6) Could not resolve host`
**Cause**: DNS resolution problems
**Solution**:
```bash
# Test DNS resolution
nslookup github.com

# If DNS is broken, temporarily use public DNS
echo "nameserver 8.8.8.8" > /etc/resolv.conf

# Fix permanent DNS configuration
nano /etc/systemd/resolved.conf
# Add: DNS=8.8.8.8 1.1.1.1
systemctl restart systemd-resolved
```

#### Issue: "Repository configuration failed"
**Error**: APT repository errors after script
**Cause**: Enterprise repository conflicts
**Solution**:
```bash
# Manual cleanup
rm /etc/apt/sources.list.d/pve-enterprise.list
rm /etc/apt/sources.list.d/ceph.list

# Add community repository
echo "deb http://download.proxmox.com/debian/pve bullseye pve-no-subscription" > /etc/apt/sources.list.d/pve-no-subscription.list

apt update
```

#### Issue: "Subscription nag still appears"
**Error**: Nag dialog persists after script
**Cause**: Browser cache or script didn't complete
**Solution**:
```bash
# Manual removal
sed -Ezi.bak "s/(Ext.Msg.show\(\{\s+title: gettext\('No valid sub)/void\(\{ \/\/\1/g" /usr/share/javascript/proxmox-widget-toolkit/proxmoxlib.js
systemctl restart pveproxy
# Clear browser cache
```

### Microcode Installation Issues

#### Issue: "Unknown processor vendor"
**Error**: Playbook fails at processor detection
**Cause**: Non-standard processor information
**Solution**:
```bash
# Check processor information
cat /proc/cpuinfo | grep "model name"
lscpu | grep Vendor

# Manual microcode installation
# For Intel:
apt install intel-microcode
# For AMD:  
apt install amd64-microcode

update-initramfs -u -k all
```

#### Issue: "Microcode not loaded after reboot"
**Error**: `dmesg | grep microcode` shows old version
**Cause**: Secure Boot or BIOS settings
**Solution**:
```bash
# Check if microcode package is installed
dpkg -l | grep microcode

# Check BIOS settings
# - Disable Secure Boot temporarily
# - Enable CPU microcode updates in BIOS

# Force microcode reload
echo 1 > /sys/devices/system/cpu/microcode/reload
```

### Netdata Monitoring Issues

#### Issue: "Cannot claim node to Netdata Cloud"
**Error**: Claim command fails with authentication errors
**Cause**: Incorrect token or network issues
**Solution**:
```bash
# Verify claim token format
echo "Token length: ${#netdata_claim_token}"
# Should be around 200+ characters

# Test network connectivity
curl -v https://app.netdata.cloud

# Manual claim attempt
netdata-claim.sh -token=YOUR_TOKEN -rooms=YOUR_ROOM_ID -url=https://app.netdata.cloud

# Check claim status
cat /var/lib/netdata/cloud.d/claimed_id
```

#### Issue: "Netdata service won't start"
**Error**: `systemctl status netdata` shows failed
**Cause**: Port conflicts or configuration errors
**Solution**:
```bash
# Check what's using port 19999
netstat -tlnp | grep 19999
ss -tlnp | grep 19999

# Check Netdata logs
journalctl -u netdata -f

# Reset Netdata configuration
systemctl stop netdata
rm -rf /etc/netdata/netdata.conf
systemctl start netdata
```

#### Issue: "Node appears offline in Netdata Cloud"
**Error**: Node shows as disconnected
**Cause**: Firewall or proxy issues
**Solution**:
```bash
# Check outbound HTTPS connectivity
curl -I https://app.netdata.cloud

# Check for proxy configuration
env | grep -i proxy

# Verify Netdata cloud configuration
cat /etc/netdata/cloud.conf

# Test local Netdata API
curl http://localhost:19999/api/v1/info
```

### Kernel Cleanup Issues

#### Issue: "Cannot remove current kernel"
**Error**: Script tries to remove running kernel
**Cause**: Kernel detection logic error
**Solution**:
```bash
# Check current kernel
uname -r

# List installed kernels
dpkg -l | grep pve-kernel

# Manual selective removal (NEVER remove current kernel)
apt remove pve-kernel-OLD-VERSION
```

#### Issue: "Boot fails after kernel cleanup"
**Error**: System won't boot after cleanup
**Cause**: All kernels removed or GRUB misconfigured
**Solution**:
```bash
# Boot from rescue media
# Reinstall kernel packages
apt install pve-kernel-5.15

# Rebuild initramfs
update-initramfs -c -k all

# Update GRUB
update-grub
```

### IOMMU/PCI Passthrough Issues

#### Issue: "IOMMU not detected after configuration"
**Error**: `dmesg | grep -i iommu` shows no IOMMU
**Cause**: BIOS settings or hardware doesn't support IOMMU
**Solution**:
```bash
# Verify BIOS settings
# Intel: Enable VT-d
# AMD: Enable AMD-Vi or IOMMU

# Check if CPU supports IOMMU
# Intel:
grep -E "(vmx|svm)" /proc/cpuinfo
# AMD:
grep -E "flags.*svm" /proc/cpuinfo

# Check kernel command line
cat /proc/cmdline | grep iommu
```

#### Issue: "Boot manager detection failed"
**Error**: Cannot determine GRUB vs systemd-boot
**Cause**: Non-standard boot configuration
**Solution**:
```bash
# Check boot manager manually
efibootmgr -v
ls /sys/firmware/efi && echo "UEFI" || echo "Legacy BIOS"

# Manual GRUB configuration
nano /etc/default/grub
# Add to GRUB_CMDLINE_LINUX_DEFAULT: intel_iommu=on iommu=pt
update-grub

# Manual systemd-boot configuration
nano /etc/kernel/cmdline  
# Add: intel_iommu=on iommu=pt
pve-efiboot-tool refresh
```

#### Issue: "VFIO modules won't load"
**Error**: `lsmod | grep vfio` shows nothing
**Cause**: Conflicting drivers or configuration errors
**Solution**:
```bash
# Check for conflicting drivers
lsmod | grep nouveau  # NVIDIA conflict
lsmod | grep amdgpu   # AMD conflict

# Blacklist conflicting drivers
echo "blacklist nouveau" >> /etc/modprobe.d/blacklist.conf

# Force load VFIO modules
modprobe vfio
modprobe vfio_pci
modprobe vfio_iommu_type1

# Check dmesg for errors
dmesg | grep -i vfio
```

### NVIDIA GPU Setup Issues

#### Issue: "No NVIDIA GPUs detected" (but you have one)
**Error**: `lspci | grep -i nvidia` returns nothing
**Cause**: GPU not properly installed or powered
**Solution**:
```bash
# Check PCI devices
lspci | grep -i vga
lspci | grep -i display
lspci -nn | grep -E "VGA|Display"

# Check power connections
# Verify PCIe slot is working
# Try reseating GPU

# Check BIOS settings
# Enable PCIe slots
# Set PCIe to Gen3/Gen4 if auto-detect fails
```

#### Issue: "NVIDIA driver installation fails"
**Error**: Driver compilation errors
**Cause**: Missing kernel headers or DKMS issues
**Solution**:
```bash
# Install required packages
apt update
apt install build-essential dkms linux-headers-$(uname -r)

# Check kernel headers match running kernel
uname -r
ls /usr/src/linux-headers-*

# Clean and retry driver installation
apt remove --purge nvidia-*
apt autoremove
apt install nvidia-driver-535
```

#### Issue: "GPU not accessible in LXC"
**Error**: `nvidia-smi` works on host but fails in container
**Cause**: Device permissions or mount issues
**Solution**:
```bash
# Check device nodes exist
ls -la /dev/nvidia*

# Verify LXC configuration
cat /etc/pve/lxc/VMID.conf | grep nvidia

# Check cgroup permissions
cat /sys/fs/cgroup/devices/lxc/VMID/devices.list | grep 195

# Manual device creation in LXC
pct enter VMID
mknod /dev/nvidia0 c 195 0
mknod /dev/nvidiactl c 195 255
chmod 666 /dev/nvidia*
```

#### Issue: "Test LXC creation fails"
**Error**: Cannot create test container
**Cause**: Template download issues or storage problems
**Solution**:
```bash
# Check storage availability
pvesm status
df -h /var/lib/vz

# Download template manually
pveam update
pveam download local ubuntu-22.04-standard_22.04-1_amd64.tar.zst

# Check LXC creation manually
pct create 999 local:vztmpl/ubuntu-22.04-standard_22.04-1_amd64.tar.zst --hostname test --memory 1024 --rootfs local:8 --unprivileged 0
```

### Backup Server Connection Issues

#### Issue: "Cannot connect to PBS"
**Error**: Connection refused or timeout
**Cause**: Network, firewall, or PBS service issues
**Solution**:
```bash
# Test basic connectivity
ping PBS_SERVER_IP
telnet PBS_SERVER_IP 8007

# Check PBS service status (on PBS server)
systemctl status proxmox-backup-proxy

# Verify PBS is listening
ss -tlnp | grep 8007

# Test HTTPS connectivity
curl -k https://PBS_SERVER_IP:8007/api2/json/version
```

#### Issue: "Authentication failed to PBS"
**Error**: Invalid credentials or API token
**Cause**: Wrong username, password, or permissions
**Solution**:
```bash
# Verify credentials on PBS web interface
# Go to https://PBS_SERVER_IP:8007

# Check user permissions in PBS
# User needs: DatastoreBackup, DatastoreAudit

# Test authentication manually
curl -k -X POST https://PBS_SERVER_IP:8007/api2/json/access/ticket \
  -d "username=backup@pbs&password=YOUR_PASSWORD"
```

#### Issue: "Storage shows as unavailable"
**Error**: PBS storage shows offline in Proxmox
**Cause**: Network issues or PBS datastore problems
**Solution**:
```bash
# Check storage status
pvesm status pbs-backup

# Test storage manually
pvesm list pbs-backup

# Check PBS datastore (on PBS server)
proxmox-backup-manager datastore list
```

## Frequently Asked Questions

### General Questions

**Q: Do I need to run playbooks in a specific order?**
A: Yes, use this order:
1. `post-install.yml` (always first)
2. `microcode.yml` (recommended)
3. `netdata.yml` (optional)
4. `kernel-clean.yml` (optional)
5. `iommu-pci-passthrough.yml` (if needed)
6. `nvidia-setup.yml` (if applicable)
7. `backup-server-connection.yml` (optional)

Or use `full-proxmox-setup.yml` which runs them in the correct order.

**Q: Can I run playbooks multiple times?**
A: Yes, all playbooks are idempotent. They detect existing configurations and won't break working setups.

**Q: What happens if I cancel a playbook mid-execution?**
A: The playbook stops where cancelled. You can safely re-run it - it will continue from where it can detect completion.

**Q: Do I need internet access during setup?**
A: Yes, playbooks download community scripts and packages. Ensure your Proxmox node can reach the internet.

### Configuration Questions

**Q: How do I skip certain components?**
A: Use the `full-proxmox-setup.yml` with custom variables:
```bash
ansible-playbook full-proxmox-setup.yml -l pve01 -e run_nvidia_setup=false
```

**Q: Can I customize the test LXC specifications?**
A: Yes, edit variables in `nvidia-setup.yml` or pass them:
```bash
ansible-playbook nvidia-setup.yml -l pve01 -e test_lxc_memory=8192
```

**Q: How do I use different Netdata settings?**
A: Edit `inventory/group_vars/proxmox.yml` and customize the netdata_* variables.

### Hardware Questions

**Q: My system has both Intel and NVIDIA GPUs - will this work?**
A: Yes, the NVIDIA playbook only configures NVIDIA GPUs. Intel integrated graphics are unaffected.

**Q: Can I use AMD GPUs instead of NVIDIA?**
A: The current playbooks are NVIDIA-specific. AMD GPU support would require additional playbooks.

**Q: What if I don't have NVIDIA GPUs?**
A: The NVIDIA playbook detects this and gracefully skips all GPU-related configuration.

**Q: My CPU is not Intel or AMD - will IOMMU work?**
A: The playbook will fail with an unknown processor error. You'll need to configure IOMMU manually.

### Security Questions

**Q: Are the community scripts safe to run?**
A: The scripts come from the official Proxmox community repository and are widely used. However, always review scripts before running in production.

**Q: What sensitive data do I need to protect?**
A: Your Netdata claim token and PBS credentials. Use the template system to avoid committing secrets.

**Q: Can I run this in a production environment?**
A: Yes, but test thoroughly in a lab environment first. Always have backups and rollback plans.

### Troubleshooting Questions

**Q: How do I check what changed during setup?**
A: Check the log files in `/var/log/pve-*.log` on each node.

**Q: What if my node won't boot after setup?**
A: Use the emergency rollback procedures at the top of this document. All configurations are backed up before changes.

**Q: How do I get help if something goes wrong?**
A: 
1. Check this troubleshooting guide
2. Look at the community script documentation
3. Check Proxmox forums for similar issues
4. Review the playbook logs for specific errors

**Q: Can I undo all changes made by the playbooks?**
A: Yes, each playbook creates backup files. See the rollback procedures section in the main setup guide.

## Performance Tuning

### Common Performance Issues

**Q: Setup is very slow**
A: 
- Check internet connectivity speed
- Ensure adequate resources (2+ CPU cores, 4GB+ RAM)
- Run `ansible-playbook` with `-f 1` to reduce parallel connections

**Q: NVIDIA driver installation takes forever**
A: 
- This is normal - DKMS compilation can take 10-30 minutes
- Ensure adequate CPU and memory resources
- Check `/var/log/nvidia-installer.log` for progress

**Q: Netdata claiming is slow**
A:
- Network connectivity to Netdata Cloud may be slow
- Try again later if cloud services are busy
- Check for proxy or firewall issues

## Getting Additional Help

### Log Files to Check
Always check these files when troubleshooting:
- `/var/log/pve-post-install.log` - Post-install script output
- `/var/log/pve-microcode.log` - Microcode installation log
- `/var/log/pve-netdata.log` - Netdata setup and claiming
- `/var/log/pve-kernel-clean.log` - Kernel cleanup results
- `/var/log/pve-iommu-config.log` - IOMMU configuration
- `/var/log/pve-nvidia-setup.log` - NVIDIA setup results
- `/var/log/pve-pbs-connection.log` - Backup server connection

### Community Resources
- [Proxmox Community Scripts](https://community-scripts.github.io/ProxmoxVE/) - Official script documentation
- [Proxmox VE Forum](https://forum.proxmox.com/) - Community support
- [Proxmox VE Documentation](https://pve.proxmox.com/pve-docs/) - Official documentation
- [r/Proxmox](https://reddit.com/r/Proxmox) - Reddit community

### Debug Mode
Run playbooks with extra verbosity for debugging:
```bash
ansible-playbook playbook.yml -l node -vvv
```

Add `--check` to see what would change without making changes:
```bash
ansible-playbook playbook.yml -l node --check
```

## Error Code Reference

### Exit Codes
- `0` - Success
- `1` - General error
- `2` - Misuse of shell command
- `4` - Permission denied
- `124` - Command timeout
- `130` - Script interrupted (Ctrl+C)

### Common Error Messages
| Error Message | Likely Cause | Solution |
|--------------|--------------|----------|
| "Connection refused" | SSH or networking issue | Check SSH service, firewall |
| "Permission denied" | Insufficient privileges | Ensure user has sudo access |
| "No space left on device" | Disk full | Free up space or expand storage |
| "Command not found" | Missing package or PATH issue | Install required packages |
| "Repository not found" | Network or DNS issue | Check internet connectivity |
| "Process killed" | Out of memory | Increase system memory |

Remember: When in doubt, check the logs first!