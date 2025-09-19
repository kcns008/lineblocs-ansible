# Docker Compose Management via Ansible

This document explains how to manage Docker Compose services using Ansible playbooks instead of manual docker-compose commands.

## Overview

All Docker Compose operations are now managed through Ansible playbooks, providing:
- Consistent deployment across environments
- Idempotent operations
- Better error handling and logging
- Role-based access control
- Integration with existing Ansible workflows

## Available Playbooks

### 1. Deployment and Service Management

**Main Deployment:**
```bash
ansible-playbook -i inventory.ini deploy.yml
```
This playbook includes the Docker Compose role and automatically starts all services.

**Service Status:**
```bash
ansible-playbook -i inventory.ini docker-compose-status.yml
```
Check the status of all Docker Compose services with health information.

**View Logs:**
```bash
# All services
ansible-playbook -i inventory.ini docker-compose-logs.yml

# Specific service
ansible-playbook -i inventory.ini docker-compose-logs.yml -e "service_name=mysqldb"

# Follow logs (real-time)
ansible-playbook -i inventory.ini docker-compose-logs.yml -e "follow_logs=true"
```

**Restart Services:**
```bash
ansible-playbook -i inventory.ini docker-compose-restart.yml
```

**Stop Services:**
```bash
# Stop containers only
ansible-playbook -i inventory.ini docker-compose-stop.yml

# Stop containers and remove volumes
ansible-playbook -i inventory.ini docker-compose-stop.yml -e "remove_volumes=true"
```

### 2. Docker Compose Role Tasks

The `docker-compose` role includes the following task files:

- `tasks/main.yml` - Complete deployment (pull, down, up, health checks)
- `tasks/status.yml` - Service status and resource monitoring
- `tasks/restart.yml` - Service restart with health verification
- `tasks/stop.yml` - Graceful service shutdown
- `tasks/logs.yml` - Log viewing and error detection

## Key Features

### 1. Automated Health Checks
- Database connectivity verification
- Web service response checking
- Container health monitoring
- Resource usage tracking

### 2. Error Handling
- Configuration validation before deployment
- Graceful failure recovery
- Comprehensive error reporting
- Service health verification

### 3. Performance Optimizations
- Parallel image pulling
- Optimized service startup sequence
- Resource monitoring and alerts
- Efficient log management

### 4. Security
- Environment variable management
- Secure credential handling
- Role-based access control
- Audit logging

## Migration from Manual Commands

### Old Way (Manual):
```bash
cd /opt/lineblocs
docker-compose up -d
docker-compose ps
docker-compose logs -f
docker-compose restart
docker-compose down
```

### New Way (Ansible):
```bash
# Deploy
ansible-playbook -i inventory.ini deploy.yml

# Check status
ansible-playbook -i inventory.ini docker-compose-status.yml

# View logs
ansible-playbook -i inventory.ini docker-compose-logs.yml

# Restart services
ansible-playbook -i inventory.ini docker-compose-restart.yml

# Stop services
ansible-playbook -i inventory.ini docker-compose-stop.yml
```

## Integration with Main Deployment

The Docker Compose role is automatically included in the main deployment playbook (`deploy.yml`) at position 4:

```yaml
roles:
  - docker           # Install Docker
  - lineblocs        # Setup application
  - environment      # Configure environment
  - docker-compose   # Deploy and start services
  - dns              # Configure DNS
```

## Configuration

### Environment Variables
All environment variables are managed through the `environment` role and stored in the `.env` file.

### Service Profiles
Use Ansible variables to control service profiles:

```yaml
# In vars files
include_mysql: true
voip_services: true
```

### Custom Service Management
Create custom playbooks for specific scenarios:

```yaml
---
- name: Custom Service Management
  hosts: lineblocs_servers
  become: yes
  vars_files:
    - vars/main.yml
  
  tasks:
    - name: Include specific service management
      include_role:
        name: docker-compose
        tasks_from: custom
```

## Benefits

1. **Consistency**: Same commands work across all environments
2. **Auditability**: All operations are logged and trackable
3. **Safety**: Built-in validation and health checks
4. **Scalability**: Easy to manage multiple servers
5. **Integration**: Works with existing Ansible workflows
6. **Maintenance**: Centralized management and updates

## Troubleshooting

### Common Issues

1. **Service fails to start**: Check logs with the logs playbook
2. **Configuration errors**: Use the status playbook for health checks
3. **Resource issues**: Status playbook includes resource monitoring
4. **Connectivity problems**: Health checks verify network connectivity

### Debug Commands

```bash
# Detailed status with health checks
ansible-playbook -i inventory.ini docker-compose-status.yml -v

# Error logs only
ansible-playbook -i inventory.ini docker-compose-logs.yml | grep -i error

# Force restart with health verification
ansible-playbook -i inventory.ini docker-compose-restart.yml -e "force_restart=true"
```

## Best Practices

1. Always use Ansible playbooks instead of manual docker-compose commands
2. Run status checks before making changes
3. Use logs playbook for troubleshooting
4. Test changes in staging environment first
5. Keep inventory and variables files updated
6. Monitor service health regularly