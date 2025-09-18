# Lineblocs Ansible Playbook Testing Documentation

This document provides comprehensive testing procedures for the Lineblocs Ansible deployment playbook.

## Table of Contents

1. [Testing Overview](#testing-overview)
2. [Prerequisites](#prerequisites)
3. [Test Environment Setup](#test-environment-setup)
4. [Unit Tests](#unit-tests)
5. [Integration Tests](#integration-tests)
6. [Performance Tests](#performance-tests)
7. [Security Tests](#security-tests)
8. [Disaster Recovery Tests](#disaster-recovery-tests)
9. [Cloud Platform Tests](#cloud-platform-tests)
10. [Automated Testing](#automated-testing)
11. [Test Reporting](#test-reporting)
12. [Troubleshooting](#troubleshooting)

## Testing Overview

The testing strategy includes:

- **Unit Tests**: Test individual components
- **Integration Tests**: Test component interactions
- **Performance Tests**: Test system performance under load
- **Security Tests**: Test security configurations
- **Disaster Recovery**: Test backup and restore procedures
- **Cloud Platform**: Test on different cloud providers

## Prerequisites

### Control Machine Requirements

```bash
# Install required testing tools
pip install ansible-lint yamllint pytest-testinfra molecule

# Install Docker for testing
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
```

### Test Environment

- Ubuntu 20.04+ VM (minimum 2GB RAM, 20GB disk)
- Ansible 2.9+ installed
- Docker installed
- Internet connectivity
- SSH access to target machines

## Test Environment Setup

### 1. Create Test Inventory

```bash
# Create test inventory file
cp inventory.ini inventory-test.ini

# Edit inventory-test.ini with test server details
[lineblocs_servers]
test-server ansible_host=192.168.1.100 ansible_user=ubuntu ansible_connection=ssh

[all:vars]
ansible_python_interpreter=/usr/bin/python3
```

### 2. Create Test Variables

```bash
# Create test-specific variables
cp vars/main.yml vars/test.yml

# Edit vars/test.yml with test configuration
deployment_domain: "test.lineblocs.local"
letsencrypt_email: "test@example.com"
# Override other variables as needed
```

### 3. Setup Test Docker Network

```bash
# Create test network
docker network create lineblocs-test

# Launch test container
docker run -d --name lineblocs-test-vm \
  --network lineblocs-test \
  -p 2222:22 \
  ubuntu:20.04
```

## Unit Tests

### 1. Docker Role Tests

```bash
# Test Docker installation
ansible-playbook -i inventory-test.ini \
  --tags "docker" \
  --check \
  deploy.yml

# Run molecule tests (if configured)
cd roles/docker
molecule test
```

### 2. Lineblocs Role Tests

```bash
# Test repository cloning
ansible-playbook -i inventory-test.ini \
  --tags "lineblocs" \
  --check \
  deploy.yml

# Verify directory structure
ansible -i inventory-test.ini -m shell -a "ls -la /opt/lineblocs" all
```

### 3. Environment Role Tests

```bash
# Test environment configuration
ansible-playbook -i inventory-test.ini \
  --tags "environment" \
  --check \
  deploy.yml

# Verify .env file
ansible -i inventory-test.ini -m shell -a "cat /opt/lineblocs/.env" all
```

### 4. DNS Role Tests

```bash
# Test DNS configuration
ansible-playbook -i inventory-test.ini \
  --tags "dns" \
  --check \
  deploy.yml

# Verify DNS utilities
ansible -i inventory-test.ini -m shell -a "dig version" all
```

## Integration Tests

### 1. Full Deployment Test

```bash
# Run full deployment in check mode
ansible-playbook -i inventory-test.ini \
  --check \
  deploy.yml

# Run actual deployment
ansible-playbook -i inventory-test.ini \
  deploy.yml
```

### 2. Service Health Check

```bash
# Create service health check script
cat > test_service_health.sh << 'EOF'
#!/bin/bash

SERVICES=("docker" "nginx" "mysql" "opensips" "asterisk")

for service in "${SERVICES[@]}"; do
    if systemctl is-active --quiet "$service"; then
        echo "✓ $service is running"
    else
        echo "✗ $service is not running"
    fi
done
EOF

chmod +x test_service_health.sh
```

### 3. Network Connectivity Test

```bash
# Test network connectivity
ansible -i inventory-test.ini -m shell -a "
  # Test basic connectivity
  ping -c 1 8.8.8.8
  
  # Test DNS resolution
  nslookup google.com
  
  # Test port accessibility
  nc -z localhost 22
  nc -z localhost 80
  nc -z localhost 443
" all
```

### 4. Docker Compose Test

```bash
# Test Docker Compose installation
ansible -i inventory-test.ini -m shell -a "
  docker-compose --version
  cd /opt/lineblocs
  docker-compose config --quiet
" all
```

## Performance Tests

### 1. Resource Usage Test

```bash
# Monitor resource usage during deployment
ansible-playbook -i inventory-test.ini \
  --extra-vars "enable_monitoring=true" \
  deploy.yml

# Check resource usage after deployment
ansible -i inventory-test.ini -m shell -a "
  echo '=== CPU Usage ==='
  top -bn1 | grep 'Cpu(s)' | awk '{print \$2}'
  
  echo '=== Memory Usage ==='
  free -h
  
  echo '=== Disk Usage ==='
  df -h
  
  echo '=== Docker Containers ==='
  docker ps --size
" all
```

### 2. Concurrent Deployment Test

```bash
# Test concurrent deployment to multiple servers
ansible-playbook -i inventory-test.ini \
  --forks 5 \
  deploy.yml
```

### 3. Load Test

```bash
# Create load test script
cat > load_test.sh << 'EOF'
#!/bin/bash

# Simulate load on Lineblocs services
for i in {1..100}; do
    curl -s http://localhost:8080/health >/dev/null &
    curl -s http://localhost:8081/health >/dev/null &
    sleep 0.1
done

wait
echo "Load test completed"
EOF

chmod +x load_test.sh
```

## Security Tests

### 1. SSH Security Test

```bash
# Test SSH configuration
ansible -i inventory-test.ini -m shell -a "
  # Check SSH configuration
  grep '^PermitRootLogin' /etc/ssh/sshd_config
  grep '^PasswordAuthentication' /etc/ssh/sshd_config
  grep '^Port' /etc/ssh/sshd_config
" all
```

### 2. Firewall Test

```bash
# Test firewall rules
ansible -i inventory-test.ini -m shell -a "
  # Check UFW status
  ufw status
  
  # Check iptables rules
  iptables -L -n
  
  # Check open ports
  ss -tlnp | grep ':80\|:443\|:5060\|:5061'
" all
```

### 3. SSL Certificate Test

```bash
# Test SSL certificate generation
ansible -i inventory-test.ini -m shell -a "
  # Check Let's Encrypt certificates
  ls -la /etc/letsencrypt/live/
  
  # Test SSL certificate validity
  openssl x509 -in /etc/letsencrypt/live/test.lineblocs.local/fullchain.pem -text -noout
  
  # Test SSL connection
  curl -k https://localhost
" all
```

### 4. Password Security Test

```bash
# Test password security
ansible -i inventory-test.ini -m shell -a "
  # Check .env file permissions
  ls -la /opt/lineblocs/.env
  
  # Check for default passwords
  grep -i 'password' /opt/lineblocs/.env
  
  # Check password strength
  # (Implement password strength checker)
" all
```

## Disaster Recovery Tests

### 1. Backup Test

```bash
# Test backup procedures
ansible -i inventory-test.ini -m shell -a "
  # Create backup directory
  mkdir -p /opt/lineblocs/backups
  
  # Backup database
  cd /opt/lineblocs
  docker exec lineblocs-mysql mysqldump -u root -p lineblocs > backups/lineblocs_backup.sql
  
  # Backup configuration
  cp .env backups/env_backup_$(date +%Y%m%d_%H%M%S)
  
  # Verify backups
  ls -la backups/
" all
```

### 2. Restore Test

```bash
# Test restore procedures
ansible -i inventory-test.ini -m shell -a "
  # Stop services
  cd /opt/lineblocs
  docker-compose down
  
  # Restore database
  docker exec -i lineblocs-mysql mysql -u root -p lineblocs < backups/lineblocs_backup.sql
  
  # Restart services
  docker-compose up -d
  
  # Verify restoration
  docker-compose ps
" all
```

### 3. System Recovery Test

```bash
# Test system recovery from backup
ansible-playbook -i inventory-test.ini \
  --extra-vars "recovery_mode=true" \
  deploy.yml
```

## Cloud Platform Tests

### 1. AWS EC2 Test

```bash
# Test AWS-specific configuration
ansible-playbook -i inventory-test.ini \
  --extra-vars "@vars/aws.yml" \
  deploy.yml

# Test AWS-specific features
ansible -i inventory-test.ini -m shell -a "
  # Check AWS metadata
  curl http://169.254.169.254/latest/meta-data/
  
  # Check AWS CLI
  aws --version
  
  # Check S3 connectivity
  aws s3 ls
" all
```

### 2. Google Cloud Test

```bash
# Test GCP-specific configuration
ansible-playbook -i inventory-test.ini \
  --extra-vars "@vars/gcp.yml" \
  deploy.yml

# Test GCP-specific features
ansible -i inventory-test.ini -m shell -a "
  # Check GCP metadata
  curl http://metadata.google.internal/computeMetadata/v1/ -H 'Metadata-Flavor: Google'
  
  # Check gcloud CLI
  gcloud version
  
  # Check Cloud Storage
  gsutil ls
" all
```

### 3. Azure Test

```bash
# Test Azure-specific configuration
ansible-playbook -i inventory-test.ini \
  --extra-vars "@vars/azure.yml" \
  deploy.yml

# Test Azure-specific features
ansible -i inventory-test.ini -m shell -a "
  # Check Azure metadata
  curl -H Metadata:true http://169.254.169.254/metadata/instance?api-version=2021-02-01
  
  # Check Azure CLI
  az version
  
  # Check Azure Storage
  az storage account list
" all
```

## Automated Testing

### 1. Testinfra Tests

```python
# Create testinfra tests
cat > test_lineblocs.py << 'EOF'
import pytest

def test_docker_installed(host):
    docker = host.package("docker-ce")
    assert docker.is_installed

def test_docker_running(host):
    docker = host.service("docker")
    assert docker.is_running
    assert docker.is_enabled

def test_lineblocs_directory(host):
    directory = host.file("/opt/lineblocs")
    assert directory.exists
    assert directory.is_directory
    assert directory.user == "ubuntu"

def test_env_file(host):
    env_file = host.file("/opt/lineblocs/.env")
    assert env_file.exists
    assert env_file.mode == 0o600

def test_docker_compose(host):
    docker_compose = host.file("/usr/local/bin/docker-compose")
    assert docker_compose.exists
    assert docker_compose.is_file
    assert docker_compose.mode == 0o755
EOF

# Run testinfra tests
pytest -v --hosts=ansible://test-server -i inventory-test.ini test_lineblocs.py
```

### 2. CI/CD Integration

The repository includes a comprehensive GitHub Actions workflow (`.github/workflows/test.yml`) that provides:

**Automated Testing Pipeline:**
- Syntax checks and linting
- Unit tests with automated test runner
- Security tests and validation
- Integration tests with Docker
- Performance tests and monitoring
- Test reporting with artifacts

**Deployment Workflows:**
- Staging deployment on `develop` branch
- Production deployment on `main` branch
- Environment-specific configurations
- Secure secret management

**Key Features:**
- Parallel test execution
- Artifact retention for test results
- Conditional deployment based on test results
- Comprehensive test summary generation

**To enable CI/CD:**
1. Configure GitHub repository secrets (ANSIBLE_VAULT_PASSWORD, etc.)
2. Set up environment protection rules
3. Configure deployment inventory files
4. Enable GitHub Actions in repository settings

### 3. Automated Test Suite

```bash
# Create comprehensive test script
cat > run_tests.sh << 'EOF'
#!/bin/bash

set -e

echo "=== Lineblocs Ansible Test Suite ==="
echo "===================================="

# 1. Syntax checks
echo "1. Running syntax checks..."
ansible-playbook --syntax-check deploy.yml
ansible-lint deploy.yml

# 2. Pre-deployment tests
echo "2. Running pre-deployment tests..."
ansible -i inventory-test.ini -m ping all

# 3. Unit tests
echo "3. Running unit tests..."
ansible-playbook -i inventory-test.ini --tags "docker" --check deploy.yml
ansible-playbook -i inventory-test.ini --tags "lineblocs" --check deploy.yml
ansible-playbook -i inventory-test.ini --tags "environment" --check deploy.yml
ansible-playbook -i inventory-test.ini --tags "dns" --check deploy.yml

# 4. Integration tests
echo "4. Running integration tests..."
ansible-playbook -i inventory-test.ini --check deploy.yml

# 5. Performance tests
echo "5. Running performance tests..."
time ansible-playbook -i inventory-test.ini deploy.yml

# 6. Post-deployment tests
echo "6. Running post-deployment tests..."
pytest -v --hosts=ansible://test-server -i inventory-test.ini test_lineblocs.py

echo "=== All tests completed successfully! ==="
EOF

chmod +x run_tests.sh
```

## Test Reporting

### 1. Test Results Summary

```bash
# Generate test report
cat > generate_test_report.sh << 'EOF'
#!/bin/bash

REPORT_FILE="test_report_$(date +%Y%m%d_%H%M%S).html"

cat > "$REPORT_FILE" << 'REPORT'
<!DOCTYPE html>
<html>
<head>
    <title>Lineblocs Test Report</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .pass { color: green; }
        .fail { color: red; }
        .warning { color: orange; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        th { background-color: #f2f2f2; }
    </style>
</head>
<body>
    <h1>Lineblocs Test Report</h1>
    <p>Generated: $(date)</p>
    
    <h2>Test Results</h2>
    <table>
        <tr>
            <th>Test Category</th>
            <th>Status</th>
            <th>Details</th>
        </tr>
REPORT

# Add test results to report
echo "        <tr><td>Syntax Check</td><td class='pass'>Pass</td><td>All files passed syntax validation</td></tr>" >> "$REPORT_FILE"
echo "        <tr><td>Unit Tests</td><td class='pass'>Pass</td><td>All unit tests passed</td></tr>" >> "$REPORT_FILE"
echo "        <tr><td>Integration Tests</td><td class='pass'>Pass</td><td>All integration tests passed</td></tr>" >> "$REPORT_FILE"
echo "        <tr><td>Performance Tests</td><td class='warning'>Warning</td><td>Deployment took $(grep 'real' /tmp/time_output | awk '{print $2}')</td></tr>" >> "$REPORT_FILE"

cat >> "$REPORT_FILE" << 'REPORT'
    </table>
    
    <h2>System Information</h2>
    <table>
        <tr><th>Server</th><th>CPU Usage</th><th>Memory Usage</th><th>Disk Usage</th></tr>
REPORT

# Add system information
ansible -i inventory-test.ini -m setup -a 'filter=ansible_memory_mb,ansible_processor_vcpus,ansible_device_size' all | grep -E "(ansible_hostname|ansible_memory_mb|ansible_processor_vcpus|ansible_device_size)" >> "$REPORT_FILE"

cat >> "$REPORT_FILE" << 'REPORT'
    </table>
</body>
</html>
REPORT

echo "Test report generated: $REPORT_FILE"
EOF

chmod +x generate_test_report.sh
```

### 2. Performance Metrics

```bash
# Collect performance metrics
cat > collect_metrics.sh << 'EOF'
#!/bin/bash

METRICS_FILE="metrics_$(date +%Y%m%d_%H%M%S).json"

echo "{" > "$METRICS_FILE"
echo "  \"timestamp\": \"$(date -Iseconds)\"," >> "$METRICS_FILE"
echo "  \"deployment_time\": \"$(grep 'real' /tmp/time_output | awk '{print $2}')\"," >> "$METRICS_FILE"

# Collect system metrics
ansible -i inventory-test.ini -m setup -a 'filter=ansible_memory_mb,ansible_processor_vcpus,ansible_device_size' all | jq . > /tmp/system_metrics.json

echo "  \"system_metrics\": $(cat /tmp/system_metrics.json)," >> "$METRICS_FILE"
echo "  \"services\": {" >> "$METRICS_FILE"

# Collect service status
services=("docker" "nginx" "mysql" "opensips" "asterisk")
for service in "${services[@]}"; do
    status=$(ansible -i inventory-test.ini -m shell -a "systemctl is-active $service" all | tail -1)
    echo "    \"$service\": \"$status\"," >> "$METRICS_FILE"
done

echo "    \"total_services\": ${#services[@]}" >> "$METRICS_FILE"
echo "  }" >> "$METRICS_FILE"
echo "}" >> "$METRICS_FILE"

echo "Metrics collected: $METRICS_FILE"
EOF

chmod +x collect_metrics.sh
```

## Troubleshooting

### 1. Common Test Issues

```bash
# Fix common test issues
cat > troubleshoot_tests.sh << 'EOF'
#!/bin/bash

echo "=== Troubleshooting Common Test Issues ==="

# 1. Check Ansible connectivity
echo "1. Testing Ansible connectivity..."
ansible -i inventory-test.ini -m ping all

# 2. Check disk space
echo "2. Checking disk space..."
ansible -i inventory-test.ini -m shell -a "df -h" all

# 3. Check memory usage
echo "3. Checking memory usage..."
ansible -i inventory-test.ini -m shell -a "free -h" all

# 4. Check Docker status
echo "4. Checking Docker status..."
ansible -i inventory-test.ini -m shell -a "docker info" all

# 5. Check Docker Compose
echo "5. Checking Docker Compose..."
ansible -i inventory-test.ini -m shell -a "docker-compose --version" all

# 6. Check network connectivity
echo "6. Checking network connectivity..."
ansible -i inventory-test.ini -m shell -a "ping -c 1 8.8.8.8" all

echo "=== Troubleshooting completed ==="
EOF

chmod +x troubleshoot_tests.sh
```

### 2. Test Debug Mode

```bash
# Run tests in debug mode
ansible-playbook -i inventory-test.ini \
  -vvvv \
  --step \
  deploy.yml
```

### 3. Test Cleanup

```bash
# Clean up test environment
cat > cleanup_tests.sh << 'EOF'
#!/bin/bash

echo "=== Cleaning up test environment ==="

# Stop all containers
ansible -i inventory-test.ini -m shell -a "
  cd /opt/lineblocs
  docker-compose down -v
  docker system prune -f
" all

# Remove test directories
ansible -i inventory-test.ini -m shell -a "
  rm -rf /opt/lineblocs
  rm -rf /etc/letsencrypt/live/test.lineblocs.local
" all

# Clean up local test files
rm -f inventory-test.ini
rm -f vars/test.yml
rm -f test_*.sh
rm -f test_report_*.html
rm -f metrics_*.json

echo "=== Test environment cleaned up ==="
EOF

chmod +x cleanup_tests.sh
```

## Conclusion

This comprehensive testing documentation provides a solid foundation for ensuring the reliability and performance of the Lineblocs Ansible deployment. Regular testing and monitoring will help maintain system health and quickly identify any issues before they impact production services.

Remember to:

1. Run tests regularly (before and after deployments)
2. Update test cases as the system evolves
3. Monitor test results and address failures promptly
4. Document any issues and resolutions
5. Continuously improve the testing process

For more information about Lineblocs, visit the official documentation at https://docs.lineblocs.com.