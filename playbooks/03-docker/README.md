# Docker Installation

**🎯 Purpose**: Automate Docker and Docker Compose installation across multiple Linux distributions. Never run another Docker install script manually!

**🎓 Learning Goals**: 
- Automate complex software installation
- Handle package repositories and GPG keys
- Configure system services
- Understand handlers and notifications
- Learn about Docker daemon configuration

## Playbooks in this directory

### `install-docker.yml`
**Complete Docker setup automation!** This playbook:
- Removes old/conflicting Docker installations
- Adds official Docker repositories
- Installs Docker CE, CLI tools, and plugins
- Configures Docker daemon with best practices
- Adds users to docker group
- Creates standard Docker directories and networks
- Installs Docker Compose plugin
- Runs verification tests

### `docker-compose-install.yml`
**Standalone Docker Compose management.** Use this to:
- Install specific Docker Compose versions
- Update existing Docker Compose
- Install standalone version if plugin doesn't work

## Quick Start

### Install Docker on All Docker Hosts
```bash
# Install on all servers marked as docker_hosts
ansible-playbook playbooks/03-docker/install-docker.yml -l docker_hosts

# Install on a specific server
ansible-playbook playbooks/03-docker/install-docker.yml -l docker01
```

### Install Only on New Servers
```bash
# Target specific server for initial setup
ansible-playbook playbooks/03-docker/install-docker.yml -l new-server
```

### Update Docker Compose Only
```bash
# Update to latest Docker Compose
ansible-playbook playbooks/03-docker/docker-compose-install.yml -e force_update=true

# Install specific version
ansible-playbook playbooks/03-docker/docker-compose-install.yml -e docker_compose_version=2.24.0
```

## What Gets Installed

### Docker Components
- **Docker CE**: Latest stable Docker Community Edition
- **Docker CLI**: Command-line interface
- **containerd.io**: Container runtime
- **Docker Buildx**: Extended build capabilities  
- **Docker Compose Plugin**: Integrated compose functionality

### Additional Tools
- **Standalone Docker Compose**: For compatibility and specific versions
- **Docker networks**: Pre-configured homelab networks
- **Directory structure**: Standard Docker data directories

## Multi-Distribution Support

| Distribution | Repository | Package Manager | Status |
|--------------|------------|----------------|--------|
| Ubuntu       | Official Docker | apt | ✅ Fully supported |
| Debian       | Official Docker | apt | ✅ Fully supported |
| CentOS 7     | Official Docker | yum | ✅ Fully supported |
| CentOS 8+    | Official Docker | dnf | ✅ Fully supported |
| RHEL 7/8/9   | Official Docker | yum/dnf | ✅ Fully supported |
| Fedora       | Official Docker | dnf | ✅ Fully supported |
| Rocky Linux  | Official Docker | dnf | ✅ Fully supported |
| AlmaLinux    | Official Docker | dnf | ✅ Fully supported |

## Configuration Features

### Docker Daemon Configuration
The playbook configures Docker with homelab-optimized settings:

```json
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "100m",
    "max-file": "3"
  },
  "storage-driver": "overlay2", 
  "live-restore": true,
  "userland-proxy": false
}
```

### Pre-configured Networks
- **homelab** (172.20.0.0/16): General container network
- **proxy** (bridge): For reverse proxy containers

### Standard Directories
- `/opt/docker-data`: Persistent container data
- `/opt/docker-compose`: Docker Compose files
- `/opt/docker-data/portainer`: Portainer management data
- `/opt/docker-data/traefik`: Traefik proxy data

## Usage Patterns

### 🆕 New Server Setup
```bash
# Complete Docker setup for new server
ansible-playbook playbooks/02-package-management/update-packages.yml -l new-server
ansible-playbook playbooks/02-package-management/install-common-packages.yml -l new-server
ansible-playbook playbooks/03-docker/install-docker.yml -l new-server
```

### 🔄 Update Existing Installation
```bash
# Update Docker Compose to latest version
ansible-playbook playbooks/03-docker/docker-compose-install.yml -e force_update=true -l docker_hosts
```

### 🎯 Selective Installation
```bash
# Install Docker without Docker Compose
ansible-playbook playbooks/03-docker/install-docker.yml --skip-tags compose

# Only run verification tests
ansible-playbook playbooks/03-docker/install-docker.yml --tags verify
```

## Available Tags

### install-docker.yml
- `cleanup` - Remove old Docker installations
- `prerequisites` - Install required packages
- `repository` - Add Docker repositories
- `install` - Install Docker packages
- `configuration` - Configure Docker daemon
- `users` - User and group management
- `directories` - Create Docker directories
- `compose` - Docker Compose installation
- `networks` - Create Docker networks
- `verify` - Installation verification
- `test` - Run hello-world test

### docker-compose-install.yml
- `download` - Download Docker Compose binary
- `symlink` - Create symbolic links
- `verify` - Verify installation
- `test` - Test functionality
- `cleanup` - Remove test files

## Customization

### Custom Docker Users
In your inventory (`inventory/group_vars/docker_hosts.yml`):
```yaml
docker_users:
  - myuser
  - developer
  - automation
```

### Custom Docker Daemon Configuration
Override the daemon config:
```yaml
docker_daemon_config:
  log-driver: "syslog"
  storage-driver: "devicemapper"
  data-root: "/custom/docker/path"
```

### Custom Networks
Add your own networks:
```yaml
docker_networks:
  - name: "production"
    driver: "bridge"
    ipam_config:
      - subnet: "172.30.0.0/16"
  - name: "monitoring"
    driver: "bridge"
```

### Custom Directories
Create additional directories:
```yaml
docker_directories:
  - "/opt/docker-data/mysql"
  - "/opt/docker-data/nginx"
  - "/opt/backups/docker"
```

## Post-Installation Steps

### 1. Verify Installation
```bash
# Test Docker
docker --version
docker run hello-world

# Test Docker Compose
docker-compose --version
```

### 2. User Group Changes
Users need to log out and back in for docker group membership to take effect:
```bash
# Check group membership
groups

# Should include 'docker' group after re-login
```

### 3. First Container
```yaml
# Create docker-compose.yml
version: '3.8'
services:
  portainer:
    image: portainer/portainer-ce:latest
    ports:
      - "9000:9000"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - portainer_data:/data
    restart: unless-stopped

volumes:
  portainer_data:
```

## Troubleshooting

### Permission Errors
```bash
# If you get permission denied errors:
# 1. Check if user is in docker group
groups

# 2. Log out and back in, or use:
newgrp docker

# 3. Restart Docker if needed
sudo systemctl restart docker
```

### Repository Errors
```bash
# If repository addition fails:
# 1. Check internet connectivity
ping download.docker.com

# 2. Manually verify repository
curl -fsSL https://download.docker.com/linux/ubuntu/gpg
```

### Service Issues
```bash
# Check Docker service status
systemctl status docker

# Check logs
journalctl -u docker -f

# Restart if needed
sudo systemctl restart docker
```

### Storage Issues
```bash
# Check Docker disk usage
docker system df

# Clean up if needed
docker system prune -a
```

## Integration with Other Playbooks

### Recommended Installation Order
1. **System updates**: `02-package-management/update-packages.yml`
2. **Common tools**: `02-package-management/install-common-packages.yml` 
3. **Docker**: `03-docker/install-docker.yml` (this playbook)
4. **Security**: `05-security/ssh-hardening.yml`
5. **User management**: `04-user-management/create-user.yml`

### Container Management Ideas
```bash
# Deploy monitoring stack
ansible-playbook playbooks/03-docker/install-docker.yml
# Then deploy Prometheus, Grafana, etc.

# Set up reverse proxy
ansible-playbook playbooks/03-docker/install-docker.yml
# Then deploy Traefik or Nginx Proxy Manager
```

## Security Considerations

### Docker Daemon Security
The playbook configures secure defaults:
- Non-root operation via docker group
- Log rotation to prevent disk filling
- Minimal userland-proxy usage

### Network Security
- Custom networks isolate containers
- No automatic port exposure
- Bridge networks by default

### Future Enhancements
Consider these additional security playbooks:
- Docker socket protection
- Image scanning automation
- Container resource limits
- Rootless Docker setup

## Docker Compose Examples

### Portainer (Container Management UI)
```yaml
version: '3.8'
services:
  portainer:
    image: portainer/portainer-ce:latest
    ports:
      - "9000:9000"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock
      - portainer_data:/data
    restart: unless-stopped
    networks:
      - homelab

volumes:
  portainer_data:

networks:
  homelab:
    external: true
```

### Traefik (Reverse Proxy)
```yaml
version: '3.8'
services:
  traefik:
    image: traefik:v3.0
    ports:
      - "80:80"
      - "443:443"
      - "8080:8080"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - /opt/docker-data/traefik:/data
    restart: unless-stopped
    networks:
      - proxy

networks:
  proxy:
    external: true
```

This is where your homelab automation gets exciting - containers everywhere! 🐳