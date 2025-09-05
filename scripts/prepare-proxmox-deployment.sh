#!/bin/bash
# Prepare Proxmox Ansible Deployment Helper Script
# 
# This script helps prepare your environment for Proxmox automation deployment
# It follows the homelab documentation strategy for secure, templated configurations

set -e  # Exit on any error

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"
CONFIG_DIR="$REPO_ROOT/configs"
INVENTORY_DIR="$REPO_ROOT/inventory"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Proxmox Deployment Preparation Helper ===${NC}"
echo "This script helps you prepare for Proxmox node automation"
echo ""

# Function to print status messages
print_status() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# Check if we're in the right directory
if [[ ! -f "$REPO_ROOT/ansible.cfg" ]] || [[ ! -d "$REPO_ROOT/playbooks/05-proxmox-setup" ]]; then
    print_error "This script must be run from the ansible_base repository root or scripts directory"
    exit 1
fi

print_status "Repository structure verified"

# Function to check if configuration is already set up
check_existing_config() {
    local config_file="$INVENTORY_DIR/group_vars/proxmox.yml"
    if [[ -f "$config_file" ]]; then
        print_warning "Existing Proxmox configuration found at $config_file"
        echo ""
        echo "Choose an option:"
        echo "1) Review existing configuration"
        echo "2) Create backup and start fresh"
        echo "3) Exit and manually review"
        echo ""
        read -p "Enter choice (1-3): " choice
        
        case $choice in
            1)
                echo ""
                print_info "Current configuration:"
                echo "----------------------------------------"
                cat "$config_file"
                echo "----------------------------------------"
                echo ""
                read -p "Continue with this configuration? (y/n): " continue_choice
                if [[ "$continue_choice" != "y" && "$continue_choice" != "Y" ]]; then
                    exit 0
                fi
                return 0
                ;;
            2)
                local backup_file="${config_file}.backup.$(date +%Y%m%d_%H%M%S)"
                cp "$config_file" "$backup_file"
                print_status "Backup created: $backup_file"
                return 1
                ;;
            3)
                exit 0
                ;;
            *)
                print_error "Invalid choice"
                exit 1
                ;;
        esac
    fi
    return 1
}

# Function to create configuration from template
create_configuration() {
    local template_file="$CONFIG_DIR/templates/proxmox/group_vars_template.yml"
    local target_file="$INVENTORY_DIR/group_vars/proxmox.yml"
    
    # Ensure target directory exists
    mkdir -p "$(dirname "$target_file")"
    
    # Copy template
    cp "$template_file" "$target_file"
    print_status "Configuration template copied to $target_file"
    
    echo ""
    print_info "Next steps:"
    echo "1. Edit the configuration file: $target_file"
    echo "2. Replace all __VARIABLES__ with your actual values"
    echo "3. Run the validation script to check your configuration"
    echo ""
}

# Function to validate configuration
validate_configuration() {
    local config_file="$INVENTORY_DIR/group_vars/proxmox.yml"
    
    if [[ ! -f "$config_file" ]]; then
        print_error "No Proxmox configuration found. Run this script to create one first."
        return 1
    fi
    
    print_info "Validating configuration..."
    
    # Check for template variables that weren't replaced
    local unreplaced_vars=$(grep -o '__[A-Z_]*__' "$config_file" 2>/dev/null || true)
    
    if [[ -n "$unreplaced_vars" ]]; then
        print_error "Found unreplaced template variables:"
        echo "$unreplaced_vars" | sort | uniq | while read var; do
            echo "  - $var"
        done
        echo ""
        print_info "Please edit $config_file and replace these variables"
        return 1
    fi
    
    print_status "No template variables found - configuration looks good"
    
    # Check for required variables
    local required_vars=(
        "netdata_claim_token"
        "netdata_claim_rooms"
    )
    
    local missing_vars=()
    for var in "${required_vars[@]}"; do
        if ! grep -q "^${var}:" "$config_file"; then
            missing_vars+=("$var")
        fi
    done
    
    if [[ ${#missing_vars[@]} -gt 0 ]]; then
        print_warning "Consider adding these optional variables:"
        for var in "${missing_vars[@]}"; do
            echo "  - $var"
        done
        echo ""
    fi
    
    print_status "Configuration validation complete"
    return 0
}

# Function to test connectivity
test_connectivity() {
    echo ""
    print_info "Testing Ansible connectivity to Proxmox nodes..."
    
    # Check if inventory exists
    if [[ ! -f "$INVENTORY_DIR/hosts.yml" ]]; then
        print_error "Inventory file not found: $INVENTORY_DIR/hosts.yml"
        return 1
    fi
    
    # Test basic connectivity
    if ansible proxmox -m ping > /dev/null 2>&1; then
        print_status "Ansible connectivity test passed"
    else
        print_error "Ansible connectivity test failed"
        print_info "Run: ansible proxmox -m ping"
        print_info "to see detailed error messages"
        return 1
    fi
    
    # Test fact gathering
    print_info "Testing fact gathering..."
    if ansible proxmox -m setup -a "filter=ansible_distribution*" > /dev/null 2>&1; then
        print_status "Fact gathering test passed"
    else
        print_error "Fact gathering test failed"
        return 1
    fi
    
    return 0
}

# Function to show deployment options
show_deployment_options() {
    echo ""
    print_info "Ready for deployment! Choose your deployment strategy:"
    echo ""
    echo "=== Individual Playbook Deployment ==="
    echo "1) Basic setup only:"
    echo "   ansible-playbook playbooks/05-proxmox-setup/post-install.yml -l proxmox"
    echo ""
    echo "2) Add monitoring:"
    echo "   ansible-playbook playbooks/05-proxmox-setup/netdata.yml -l proxmox"
    echo ""
    echo "3) GPU passthrough setup:"
    echo "   ansible-playbook playbooks/05-proxmox-setup/iommu-pci-passthrough.yml -l proxmox"
    echo "   ansible-playbook playbooks/05-proxmox-setup/nvidia-setup.yml -l proxmox"
    echo ""
    echo "=== Complete Automated Setup ==="
    echo "4) Full automation (recommended for new nodes):"
    echo "   ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l proxmox"
    echo ""
    echo "=== Testing and Validation ==="
    echo "5) Test what would change (dry run):"
    echo "   ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l proxmox --check"
    echo ""
    echo "6) Verbose output for troubleshooting:"
    echo "   ansible-playbook playbooks/05-proxmox-setup/full-proxmox-setup.yml -l proxmox -v"
    echo ""
}

# Function to show post-deployment steps
show_post_deployment() {
    echo ""
    print_info "Post-deployment verification steps:"
    echo ""
    echo "1) Check system status:"
    echo "   ansible proxmox -m shell -a 'systemctl status netdata'"
    echo ""
    echo "2) Verify GPU setup (if applicable):"
    echo "   ansible proxmox -m shell -a 'nvidia-smi'"
    echo ""
    echo "3) Check IOMMU status (if enabled):"
    echo "   ansible proxmox -m shell -a 'dmesg | grep -i iommu | head -5'"
    echo ""
    echo "4) Review setup logs:"
    echo "   ansible proxmox -m shell -a 'ls -la /var/log/pve-*.log'"
    echo ""
    echo "5) Test VM/LXC creation to ensure everything works"
    echo ""
}

# Main menu
main_menu() {
    echo "What would you like to do?"
    echo ""
    echo "1) Create new Proxmox configuration from template"
    echo "2) Validate existing configuration" 
    echo "3) Test Ansible connectivity"
    echo "4) Show deployment commands"
    echo "5) Show post-deployment verification"
    echo "6) Exit"
    echo ""
    read -p "Enter choice (1-6): " choice
    
    case $choice in
        1)
            if check_existing_config; then
                print_info "Using existing configuration"
            else
                create_configuration
            fi
            ;;
        2)
            validate_configuration
            ;;
        3)
            test_connectivity
            ;;
        4)
            show_deployment_options
            ;;
        5)
            show_post_deployment
            ;;
        6)
            exit 0
            ;;
        *)
            print_error "Invalid choice"
            exit 1
            ;;
    esac
}

# Run main menu
main_menu

echo ""
print_status "Preparation helper completed successfully!"
print_info "Review the output above and follow the next steps for your use case"