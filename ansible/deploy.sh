#!/bin/bash
# Lineblocs Deployment Script - Performance Optimized
# This script helps deploy Lineblocs using Ansible

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script configuration
SCRIPT_VERSION="2.0"
ANSIBLE_MIN_VERSION="2.9"
TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")

echo -e "${GREEN}Lineblocs Ansible Deployment Script v${SCRIPT_VERSION}${NC}"
echo "=================================================="
echo -e "${BLUE}Started at: ${TIMESTAMP}${NC}"
echo ""

# Function to display usage
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo "Options:"
    echo "  -h, --help          Show this help message"
    echo "  -c, --check         Run in check mode (dry run)"
    echo "  -v, --verbose       Verbose output"
    echo "  -t, --tags TAGS     Run specific tags only"
    echo "  -s, --skip-tags TAGS Skip specific tags"
    echo "  -l, --limit HOST    Limit to specific host"
    echo "  -f, --force         Force deployment without checks"
    echo ""
    echo "Examples:"
    echo "  $0 --check          # Dry run"
    echo "  $0 --tags docker    # Only install Docker"
    echo "  $0 --limit server1  # Deploy to server1 only"
    exit 1
}

# Parse command line arguments
CHECK_MODE=""
VERBOSE=""
TAGS=""
SKIP_TAGS=""
LIMIT=""
FORCE=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            ;;
        -c|--check)
            CHECK_MODE="--check"
            shift
            ;;
        -v|--verbose)
            VERBOSE="-v"
            shift
            ;;
        -t|--tags)
            TAGS="--tags $2"
            shift 2
            ;;
        -s|--skip-tags)
            SKIP_TAGS="--skip-tags $2"
            shift 2
            ;;
        -l|--limit)
            LIMIT="--limit $2"
            shift 2
            ;;
        -f|--force)
            FORCE="true"
            shift
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            usage
            ;;
    esac
done

# Check if ansible is installed
if ! command -v ansible &> /dev/null; then
    echo -e "${RED}Ansible is not installed. Please install it first:${NC}"
    echo "Ubuntu/Debian: sudo apt update && sudo apt install ansible"
    echo "macOS: brew install ansible"
    echo "pip: pip install ansible"
    exit 1
fi

# Check ansible version
ANSIBLE_VERSION=$(ansible --version | head -n1 | awk '{print $2}')
if ! python3 -c "from distutils.version import LooseVersion; import sys; sys.exit(0 if LooseVersion('$ANSIBLE_VERSION') >= LooseVersion('$ANSIBLE_MIN_VERSION') else 1)"; then
    echo -e "${RED}Ansible version $ANSIBLE_MIN_VERSION or higher is required. Current version: $ANSIBLE_VERSION${NC}"
    exit 1
fi

# Check if inventory is configured
if ! grep -q "ansible_host" inventory.ini; then
    echo -e "${YELLOW}Warning: No servers configured in inventory.ini${NC}"
    echo "Please edit inventory.ini and add your Ubuntu VM details"
    echo "Example:"
    echo "[lineblocs_servers]"
    echo "server1 ansible_host=192.168.1.100 ansible_user=ubuntu"
    exit 1
fi

# Check if variables are configured
if [ "$FORCE" != "true" ] && grep -q "yourdomain.com" vars/main.yml; then
    echo -e "${YELLOW}Warning: Default domain configuration detected${NC}"
    echo "Please edit vars/main.yml with your actual domain and configuration"
    echo "Use --force to skip this check"
    exit 1
fi

# Pre-deployment checks
echo -e "${BLUE}Running pre-deployment checks...${NC}"

# Check SSH connectivity
echo "Checking SSH connectivity to servers..."
ansible -i inventory.ini -m ping all

# Check disk space on control machine
echo "Checking disk space on control machine..."
if [ "$(df --output=avail / | tail -1 | tr -d ' ')" -lt 1048576 ]; then
    echo -e "${YELLOW}Warning: Low disk space on control machine${NC}"
fi

# Check available memory on control machine
echo "Checking available memory on control machine..."
if [ "$(free -m | awk 'NR==2{printf "%.1f", $7/1024}')" -lt 1 ]; then
    echo -e "${YELLOW}Warning: Low memory on control machine${NC}"
fi

echo -e "${GREEN}Pre-deployment checks completed successfully!${NC}"
echo ""

# Build ansible command
ANSIBLE_CMD="ansible-playbook -i inventory.ini $CHECK_MODE $VERBOSE $TAGS $SKIP_TAGS $LIMIT deploy.yml"

echo -e "${BLUE}Starting Lineblocs deployment...${NC}"
echo "Command: $ANSIBLE_CMD"
echo ""

# Run the Ansible playbook
if $ANSIBLE_CMD; then
    echo ""
    echo -e "${GREEN}✓ Deployment completed successfully!${NC}"
    echo ""
    echo -e "${BLUE}Next steps:${NC}"
    echo "1. Configure DNS records to point to your server"
    echo "2. Access your Lineblocs installation"
    echo ""
    echo -e "${BLUE}Service Management (via Ansible):${NC}"
    echo "- Check status: ansible-playbook -i inventory.ini docker-compose-status.yml"
    echo "- View logs: ansible-playbook -i inventory.ini docker-compose-logs.yml"
    echo "- Restart services: ansible-playbook -i inventory.ini docker-compose-restart.yml"
    echo "- Stop services: ansible-playbook -i inventory.ini docker-compose-stop.yml"
    echo ""
    echo -e "${BLUE}Additional options:${NC}"
    echo "- View specific service logs: ansible-playbook -i inventory.ini docker-compose-logs.yml -e \"service_name=mysqldb\""
else
    echo ""
    echo -e "${RED}✗ Deployment failed!${NC}"
    echo "Please check the error messages above and fix any issues"
    exit 1
fi