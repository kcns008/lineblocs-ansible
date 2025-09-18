#!/bin/bash
# Test Environment Setup Script for Lineblocs Ansible Playbook

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}Setting up test environment for Lineblocs Ansible tests${NC}"
echo "============================================================="

# Configuration
TEST_INVENTORY="inventory-test.ini"
TEST_VARS="vars/test.yml"
TEST_DOMAIN="test.lineblocs.local"
TEST_EMAIL="test@example.com"

# Create test inventory
echo -e "${BLUE}Creating test inventory...${NC}"
cat > "$TEST_INVENTORY" << EOF
# Test inventory for Lineblocs deployment
[lineblocs_servers]
test-server ansible_host=localhost ansible_connection=local

[all:vars]
ansible_python_interpreter=/usr/bin/python3
ansible_ssh_common_args='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null'
ansible_ssh_pipelining=true
EOF

# Create test variables
echo -e "${BLUE}Creating test variables...${NC}"
cat > "$TEST_VARS" << EOF
# Test variables for Lineblocs deployment
---
# Deployment configuration
deployment_path: "/tmp/lineblocs-test"
deployment_branch: "main"
lineblocs_version: "master"

# Domain configuration
deployment_domain: "$TEST_DOMAIN"
letsencrypt_email: "$TEST_EMAIL"

# Database configuration
db_host: "mysqldb"
db_user: "root_lineblocs"
db_name: "lineblocs"
db_opensips_database: "opensips"
db_port: "3306"
mariadb_port_host: "0.0.0.0:23306"

# Performance optimization settings
enable_performance_tuning: true
enable_monitoring: true
enable_log_rotation: true
enable_dns_monitoring: true

# Docker performance settings
docker_log_max_size: "10m"
docker_log_max_files: "3"
docker_storage_driver: "overlay2"

# Deployment options
configure_dns: false
use_external_db: false
enable_ssl: false  # Disabled for testing
enable_backup: false

# Test-specific settings
test_mode: true
skip_ssl_validation: true
use_test_certificates: true
EOF

# Create test directories
echo -e "${BLUE}Creating test directories...${NC}"
mkdir -p /tmp/lineblocs-test
mkdir -p /tmp/lineblocs-test/mysql/data
mkdir -p /tmp/lineblocs-test/mysql/conf
mkdir -p /tmp/lineblocs-test/certs
mkdir -p /tmp/lineblocs-test/acme
mkdir -p /tmp/lineblocs-test/vhost
mkdir -p /tmp/lineblocs-test/html
mkdir -p /tmp/lineblocs-test/logs

# Install required packages
echo -e "${BLUE}Installing required packages...${NC}"
if command -v apt-get &> /dev/null; then
    sudo apt-get update
    sudo apt-get install -y python3 python3-pip docker.io docker-compose
elif command -v yum &> /dev/null; then
    sudo yum install -y python3 python3-pip docker docker-compose
elif command -v dnf &> /dev/null; then
    sudo dnf install -y python3 python3-pip docker docker-compose
fi

# Install Python packages
echo -e "${BLUE}Installing Python packages...${NC}"
pip3 install ansible ansible-lint yamllint pytest-testinfra molecule

# Start Docker service
echo -e "${BLUE}Starting Docker service...${NC}"
sudo systemctl start docker
sudo systemctl enable docker

# Add current user to docker group
echo -e "${BLUE}Adding user to docker group...${NC}"
sudo usermod -aG docker $USER

# Create test Docker network
echo -e "${BLUE}Creating test Docker network...${NC}"
docker network create lineblocs-test-network || true

# Test Ansible installation
echo -e "${BLUE}Testing Ansible installation...${NC}"
ansible --version
ansible-lint --version

# Test Docker installation
echo -e "${BLUE}Testing Docker installation...${NC}"
docker --version
docker-compose --version

# Create test cleanup script
echo -e "${BLUE}Creating cleanup script...${NC}"
cat > cleanup_test_env.sh << 'EOF'
#!/bin/bash
# Cleanup test environment

echo "Cleaning up test environment..."

# Stop and remove all test containers
docker stop $(docker ps -q --filter "name=lineblocs-test") 2>/dev/null || true
docker rm $(docker ps -aq --filter "name=lineblocs-test") 2>/dev/null || true

# Remove test network
docker network rm lineblocs-test-network 2>/dev/null || true

# Remove test directories
sudo rm -rf /tmp/lineblocs-test

# Remove test files
rm -f inventory-test.ini
rm -f vars/test.yml
rm -f test_report.html
rm -f test_results.json
rm -f ansible_tests.log

echo "Test environment cleaned up!"
EOF

chmod +x cleanup_test_env.sh

# Create test validation script
echo -e "${BLUE}Creating validation script...${NC}"
cat > validate_test_env.sh << 'EOF'
#!/bin/bash
# Validate test environment

echo "Validating test environment..."

# Check if all required files exist
if [ ! -f "inventory-test.ini" ]; then
    echo "ERROR: inventory-test.ini not found"
    exit 1
fi

if [ ! -f "vars/test.yml" ]; then
    echo "ERROR: vars/test.yml not found"
    exit 1
fi

# Check if required directories exist
if [ ! -d "/tmp/lineblocs-test" ]; then
    echo "ERROR: Test directory not found"
    exit 1
fi

# Check if Docker is running
if ! docker info >/dev/null 2>&1; then
    echo "ERROR: Docker is not running"
    exit 1
fi

# Check if required packages are installed
if ! command -v ansible &> /dev/null; then
    echo "ERROR: Ansible not installed"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "ERROR: Docker Compose not installed"
    exit 1
fi

echo "Test environment validation completed successfully!"
EOF

chmod +x validate_test_env.sh

echo -e "${GREEN}Test environment setup completed!${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo "1. Run validation: ./validate_test_env.sh"
echo "2. Run tests: python3 run_tests.py"
echo "3. Clean up: ./cleanup_test_env.sh"
echo ""
echo -e "${BLUE}Test files created:${NC}"
echo "- $TEST_INVENTORY"
echo "- $TEST_VARS"
echo "- validate_test_env.sh"
echo "- cleanup_test_env.sh"
echo ""
echo -e "${YELLOW}Note: You may need to log out and log back in for Docker group changes to take effect.${NC}"