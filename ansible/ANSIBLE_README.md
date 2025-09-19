# Lineblocs Ansible Deployment

This repository contains Ansible playbooks for deploying Lineblocs VoIP platform on Ubuntu VMs using Docker Compose with complete Ansible automation.

## Prerequisites

- Ubuntu 20.04+ VMs with SSH access
- Ansible 2.9+ installed on your control machine
- Python 3.6+ on target machines
- DNS domain configured to point to your VMs

## Quick Start

1. **Clone this repository:**
   ```bash
   git clone https://github.com/Lineblocs/docker-deployment.git
   cd docker-deployment
   ```

2. **Configure your inventory:**
   Edit `inventory.ini` and add your Ubuntu VM details:
   ```ini
   [lineblocs_servers]
   lineblocs-server ansible_host=192.168.1.100 ansible_user=ubuntu
   ```

3. **Configure variables:**
   Edit `vars/main.yml` with your domain and configuration:
   ```yaml
   deployment_domain: "yourdomain.com"
   letsencrypt_email: "admin@yourdomain.com"
   ```

4. **Run the deployment:**
   ```bash
   ./deploy.sh
   ```
   
   **For AWS EC2 specifically:**
   ```bash
   ./deploy-aws.sh  # Includes AWS-specific checks and recommendations
   ```

## Service Management via Ansible

All Docker Compose operations are now managed through Ansible playbooks:

### Service Status
```bash
ansible-playbook -i inventory.ini docker-compose-status.yml
```

### View Logs
```bash
# All services
ansible-playbook -i inventory.ini docker-compose-logs.yml

# Specific service
ansible-playbook -i inventory.ini docker-compose-logs.yml -e "service_name=mysqldb"

# Follow logs (real-time)
ansible-playbook -i inventory.ini docker-compose-logs.yml -e "follow_logs=true"
```

### Restart Services
```bash
ansible-playbook -i inventory.ini docker-compose-restart.yml
```

### Stop Services
```bash
# Stop containers only
ansible-playbook -i inventory.ini docker-compose-stop.yml

# Stop containers and remove volumes
ansible-playbook -i inventory.ini docker-compose-stop.yml -e "remove_volumes=true"
```

## Cloud Provider Deployment

### AWS EC2 Deployment

#### Prerequisites
- AWS account with EC2 access
- AWS CLI configured (`aws configure`)
- Ubuntu 20.04+ AMI (ami-0abcdef1234567890 in us-east-1)

#### Security Group Configuration
Create a security group with these rules:
```bash
# Allow SSH access
aws ec2 authorize-security-group-ingress --group-id sg-12345678 --protocol tcp --port 22 --cidr 0.0.0.0/0

# Allow HTTP/HTTPS
aws ec2 authorize-security-group-ingress --group-id sg-12345678 --protocol tcp --port 80 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id sg-12345678 --protocol tcp --port 443 --cidr 0.0.0.0/0

# Allow VoIP (SIP)
aws ec2 authorize-security-group-ingress --group-id sg-12345678 --protocol tcp --port 5060 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id sg-12345678 --protocol tcp --port 5061 --cidr 0.0.0.0/0
aws ec2 authorize-security-group-ingress --group-id sg-12345678 --protocol udp --port 5060 --cidr 0.0.0.0/0

# Allow VoIP (RTP) - Consider restricting to known IP ranges for security
aws ec2 authorize-security-group-ingress --group-id sg-12345678 --protocol udp --port-range 10000-20000 --cidr 0.0.0.0/0
```

#### EC2 Instance Setup
```bash
# Launch EC2 instance
aws ec2 run-instances \
  --image-id ami-0abcdef1234567890 \
  --count 1 \
  --instance-type t3.medium \
  --key-name your-key-pair \
  --security-group-ids sg-12345678 \
  --block-device-mappings '[{"DeviceName":"/dev/sda1","Ebs":{"VolumeSize":20,"VolumeType":"gp3"}}]' \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=lineblocs-server}]'
```

#### Route53 DNS Configuration
```bash
# Create hosted zone (if not exists)
aws route53 create-hosted-zone --name yourdomain.com --caller-reference $(date +%s)

# Add DNS records
aws route53 change-resource-record-sets --hosted-zone-id Z123456789 \
  --change-batch '{
    "Changes": [
      {"Action": "CREATE", "ResourceRecordSet": {"Name": "yourdomain.com", "Type": "A", "TTL": 300, "ResourceRecords": [{"Value": "YOUR_EC2_PUBLIC_IP"}]}},
      {"Action": "CREATE", "ResourceRecordSet": {"Name": "app.yourdomain.com", "Type": "A", "TTL": 300, "ResourceRecords": [{"Value": "YOUR_EC2_PUBLIC_IP"}]}},
      {"Action": "CREATE", "ResourceRecordSet": {"Name": "editor.yourdomain.com", "Type": "A", "TTL": 300, "ResourceRecords": [{"Value": "YOUR_EC2_PUBLIC_IP"}]}},
      {"Action": "CREATE", "ResourceRecordSet": {"Name": "call-route-editor.yourdomain.com", "Type": "A", "TTL": 300, "ResourceRecords": [{"Value": "YOUR_EC2_PUBLIC_IP"}]}},
      {"Action": "CREATE", "ResourceRecordSet": {"Name": "internals.yourdomain.com", "Type": "A", "TTL": 300, "ResourceRecords": [{"Value": "YOUR_EC2_PUBLIC_IP"}]}},
      {"Action": "CREATE", "ResourceRecordSet": {"Name": "dbeditor.yourdomain.com", "Type": "A", "TTL": 300, "ResourceRecords": [{"Value": "YOUR_EC2_PUBLIC_IP"}]}}
    ]
  }'
```

#### AWS-Specific Variables
```yaml
# In vars/main.yml for AWS
deployment_domain: "yourdomain.com"
letsencrypt_email: "admin@yourdomain.com"

# Use EBS-backed storage
db_host: "mysqldb"  # or RDS endpoint

# AWS networking
rtpproxy_ipv4: "127.0.0.1"  # or internal IP
```

### Google Cloud Platform (GCP) Deployment

#### Prerequisites
- GCP project with Compute Engine API enabled
- `gcloud` CLI configured (`gcloud init`)

#### Firewall Rules
```bash
# Create firewall rules
gcloud compute firewall-rules create lineblocs-web \
  --allow tcp:80,tcp:443 \
  --target-tags lineblocs \
  --description "Allow HTTP/HTTPS traffic"

gcloud compute firewall-rules create lineblocs-voip \
  --allow tcp:5060,tcp:5061,udp:5060,udp:10000-20000 \
  --target-tags lineblocs \
  --description "Allow VoIP traffic"
```

#### VM Instance Setup
```bash
# Create VM instance
gcloud compute instances create lineblocs-server \
  --zone=us-central1-a \
  --machine-type=e2-medium \
  --network-tier=PREMIUM \
  --maintenance-policy=MIGRATE \
  --image=ubuntu-2004-focal-v20230918 \
  --image-project=ubuntu-os-cloud \
  --boot-disk-size=20GB \
  --boot-disk-type=pd-standard \
  --boot-disk-device-name=lineblocs-server \
  --tags=lineblocs \
  --metadata=startup-script="#!/bin/bash
  apt-get update
  apt-get install -y python3 python3-pip"
```

#### Cloud DNS Configuration
```bash
# Create DNS zone
gcloud dns managed-zones create lineblocs-zone \
  --dns-name=yourdomain.com. \
  --description="Lineblocs DNS zone"

# Add DNS records
gcloud dns record-sets transaction start --zone=lineblocs-zone
gcloud dns record-sets transaction add YOUR_VM_EXTERNAL_IP \
  --name=yourdomain.com. \
  --ttl=300 \
  --type=A \
  --zone=lineblocs-zone
gcloud dns record-sets transaction add YOUR_VM_EXTERNAL_IP \
  --name=app.yourdomain.com. \
  --ttl=300 \
  --type=A \
  --zone=lineblocs-zone
# Add other subdomains...
gcloud dns record-sets transaction execute --zone=lineblocs-zone
```

### Microsoft Azure Deployment

#### Prerequisites
- Azure subscription with VM access
- Azure CLI configured (`az login`)

#### Network Security Group
```bash
# Create NSG
az network nsg create \
  --resource-group myResourceGroup \
  --name lineblocs-nsg \
  --location eastus

# Add security rules
az network nsg rule create \
  --resource-group myResourceGroup \
  --nsg-name lineblocs-nsg \
  --name AllowSSH \
  --priority 100 \
  --destination-port-ranges 22 \
  --access Allow \
  --protocol Tcp

az network nsg rule create \
  --resource-group myResourceGroup \
  --nsg-name lineblocs-nsg \
  --name AllowWeb \
  --priority 101 \
  --destination-port-ranges 80 443 \
  --access Allow \
  --protocol Tcp

az network nsg rule create \
  --resource-group myResourceGroup \
  --nsg-name lineblocs-nsg \
  --name AllowVoIP \
  --priority 102 \
  --destination-port-ranges 5060 5061 \
  --access Allow \
  --protocol Tcp

az network nsg rule create \
  --resource-group myResourceGroup \
  --nsg-name lineblocs-nsg \
  --name AllowRTP \
  --priority 103 \
  --destination-port-ranges 10000-20000 \
  --access Allow \
  --protocol Udp
```

#### VM Creation
```bash
# Create VM
az vm create \
  --resource-group myResourceGroup \
  --name lineblocs-vm \
  --image Ubuntu2204 \
  --admin-username azureuser \
  --generate-ssh-keys \
  --size Standard_B2s \
  --nsg lineblocs-nsg \
  --public-ip-sku Standard
```

#### Azure DNS Configuration
```bash
# Create DNS zone
az network dns zone create \
  --resource-group myResourceGroup \
  --name yourdomain.com

# Add DNS records
VM_IP=$(az vm show --resource-group myResourceGroup --name lineblocs-vm --show-details --query [publicIps] -o tsv)

az network dns record-set a add-record \
  --resource-group myResourceGroup \
  --zone-name yourdomain.com \
  --record-set-name @ \
  --ipv4-address $VM_IP

az network dns record-set a add-record \
  --resource-group myResourceGroup \
  --zone-name yourdomain.com \
  --record-set-name app \
  --ipv4-address $VM_IP
# Add other subdomains...
```

### Linode Deployment

#### Prerequisites
- Linode account
- Linode CLI configured (`linode-cli configure`)

#### Firewall Configuration
```bash
# Create firewall (through Linode Cloud Manager or CLI)
# Allow ports: 22 (SSH), 80/443 (Web), 5060/5061 (SIP), 10000-20000 (RTP)
```

#### Linode Instance Setup
```bash
# Create Linode instance
linode-cli linodes create \
  --type g6-standard-2 \
  --region us-east \
  --image linode/ubuntu20.04 \
  --label lineblocs-server \
  --root_pass "your_secure_password" \
  --authorized_keys "ssh-rsa AAAA... your_key"
```

#### DNS Configuration
```bash
# Add domain
linode-cli domains create \
  --domain yourdomain.com \
  --type master

# Get Linode IP
LINODE_IP=$(linode-cli linodes list --label lineblocs-server --json | jq -r '.[0].ipv4[0]')

# Add DNS records
linode-cli domains records-create yourdomain.com \
  --type A \
  --name "" \
  --target $LINODE_IP

linode-cli domains records-create yourdomain.com \
  --type A \
  --name "app" \
  --target $LINODE_IP

linode-cli domains records-create yourdomain.com \
  --type A \
  --name "editor" \
  --target $LINODE_IP

linode-cli domains records-create yourdomain.com \
  --type A \
  --name "call-route-editor" \
  --target $LINODE_IP

linode-cli domains records-create yourdomain.com \
  --type A \
  --name "internals" \
  --target $LINODE_IP

linode-cli domains records-create yourdomain.com \
  --type A \
  --name "dbeditor" \
  --target $LINODE_IP
```

## Cloud-Specific Configuration

### Instance Sizing Recommendations

| Cloud Provider | Instance Type | vCPUs | RAM | Storage | Use Case |
|----------------|----------------|-------|-----|---------|----------|
| AWS EC2 | t3.medium | 2 | 4GB | 20GB gp3 | Development/Testing |
| AWS EC2 | t3.large | 2 | 8GB | 50GB gp3 | Production (Small) |
| AWS EC2 | c5.xlarge | 4 | 8GB | 100GB gp3 | Production (Medium) |
| GCP | e2-medium | 2 | 4GB | 20GB pd-standard | Development/Testing |
| GCP | e2-standard-2 | 2 | 8GB | 50GB pd-standard | Production (Small) |
| GCP | n2-standard-4 | 4 | 16GB | 100GB pd-ssd | Production (Medium) |
| Azure | B2s | 2 | 4GB | 20GB Standard SSD | Development/Testing |
| Azure | B2ms | 2 | 8GB | 50GB Standard SSD | Production (Small) |
| Azure | D4s_v3 | 4 | 16GB | 100GB Premium SSD | Production (Medium) |
| Linode | Linode 4GB | 2 | 4GB | 50GB SSD | Development/Testing |
| Linode | Linode 8GB | 4 | 8GB | 100GB SSD | Production (Small) |

### Cloud Database Options

#### AWS RDS MySQL
```yaml
# In vars/main.yml
use_external_db: true
db_host: "lineblocs-db.cluster-xxxx.us-east-1.rds.amazonaws.com"
db_user: "lineblocs_user"
db_password: "your_secure_password"
db_name: "lineblocs"
db_opensips_database: "opensips"
```

#### Google Cloud SQL
```yaml
use_external_db: true
db_host: "lineblocs-db:us-central1:lineblocs-instance"
db_user: "lineblocs_user"
db_password: "your_secure_password"
```

#### Azure Database for MySQL
```yaml
use_external_db: true
db_host: "lineblocs-db.mysql.database.azure.com"
db_user: "lineblocs_user@lineblocs-db"
db_password: "your_secure_password"
```

### Cloud Storage for Backups

#### AWS S3
```bash
# Configure AWS CLI for backups
aws configure

# Backup script example
docker exec lineblocs-mysql mysqldump -u root -p lineblocs > /tmp/lineblocs_backup.sql
aws s3 cp /tmp/lineblocs_backup.sql s3://lineblocs-backups/$(date +%Y%m%d_%H%M%S)_lineblocs.sql
```

#### Google Cloud Storage
```bash
# Install gcloud SDK
# Backup to GCS
docker exec lineblocs-mysql mysqldump -u root -p lineblocs | gsutil cp - gs://lineblocs-backups/$(date +%Y%m%d_%H%M%S)_lineblocs.sql
```

#### Azure Blob Storage
```bash
# Install Azure CLI
# Backup to Azure Blob
docker exec lineblocs-mysql mysqldump -u root -p lineblocs > /tmp/lineblocs_backup.sql
az storage blob upload --account-name lineblocsstorage --container-name backups --name $(date +%Y%m%d_%H%M%S)_lineblocs.sql --file /tmp/lineblocs_backup.sql
```

## High Availability Considerations

### Load Balancing

#### AWS Application Load Balancer
```bash
# Create ALB
aws elbv2 create-load-balancer \
  --name lineblocs-alb \
  --subnets subnet-12345 subnet-67890 \
  --security-groups sg-123456

# Add target group for web services
aws elbv2 create-target-group \
  --name lineblocs-web \
  --protocol HTTP \
  --port 80 \
  --vpc-id vpc-12345

# Register targets (your EC2 instances)
aws elbv2 register-targets \
  --target-group-arn arn:aws:elasticloadbalancing:... \
  --targets Id=i-1234567890abcdef0
```

#### GCP Load Balancer
```bash
# Create backend service
gcloud compute backend-services create lineblocs-backend \
  --protocol HTTP \
  --health-checks lineblocs-health-check \
  --global

# Add instance group
gcloud compute backend-services add-backend lineblocs-backend \
  --instance-group lineblocs-group \
  --instance-group-zone us-central1-a \
  --global
```

### Auto Scaling

#### AWS Auto Scaling Group
```bash
# Create launch template
aws ec2 create-launch-template \
  --launch-template-name lineblocs-template \
  --launch-template-data '{"ImageId":"ami-12345678","InstanceType":"t3.medium"}'

# Create auto scaling group
aws autoscaling create-auto-scaling-group \
  --auto-scaling-group-name lineblocs-asg \
  --launch-template LaunchTemplateName=lineblocs-template \
  --min-size 1 \
  --max-size 3 \
  --desired-capacity 1 \
  --availability-zones us-east-1a
```

## Monitoring and Logging

### Cloud Monitoring Setup

#### AWS CloudWatch
```bash
# Enable CloudWatch agent
aws ec2 run-instances --monitoring Enabled=true ...

# Create CloudWatch alarm for CPU utilization
aws cloudwatch put-metric-alarm \
  --alarm-name lineblocs-high-cpu \
  --alarm-description "Alarm when CPU exceeds 70%" \
  --metric-name CPUUtilization \
  --namespace AWS/EC2 \
  --statistic Average \
  --period 300 \
  --threshold 70 \
  --comparison-operator GreaterThanThreshold \
  --dimensions Name=InstanceId,Value=i-1234567890abcdef0
```

#### GCP Cloud Monitoring
```bash
# Enable Cloud Monitoring
gcloud services enable monitoring.googleapis.com

# Create uptime check
gcloud monitoring uptime-check-configs create lineblocs-uptime \
  --display-name="Lineblocs Uptime Check" \
  --http-check-path="/" \
  --http-check-port=443 \
  --monitored-resource-type=uptime_url \
  --resource-labels=host=yourdomain.com
```

#### Azure Monitor
```bash
# Enable Azure Monitor for VMs
az monitor diagnostic-settings create \
  --name lineblocs-diagnostics \
  --resource /subscriptions/.../resourceGroups/.../providers/Microsoft.Compute/virtualMachines/lineblocs-vm \
  --logs '[{"category": "VMLogs", "enabled": true}]' \
  --metrics '[{"category": "AllMetrics", "enabled": true}]' \
  --workspace /subscriptions/.../resourceGroups/.../providers/Microsoft.OperationalInsights/workspaces/lineblocs-workspace
```

## Security Best Practices

### Network Security
- Use security groups/firewall rules to restrict access to necessary ports only
- Implement network ACLs for additional layer of security
- Use private subnets for database instances
- Enable VPC flow logs for traffic monitoring

### SSL/TLS Configuration
- Use Let's Encrypt for automatic certificate management
- Consider using cloud-managed SSL certificates for load balancers
- Implement HSTS headers for enhanced security
- Regularly rotate SSL certificates

### VoIP Security
- Restrict RTP port ranges to known IP addresses when possible
- Use SIP over TLS (5061) for encrypted signaling
- Implement proper firewall rules for VoIP traffic
- Monitor for SIP scanning and brute force attacks

### Backup Security
- Encrypt backups at rest and in transit
- Use separate storage accounts/containers for backups
- Implement backup retention policies
- Test backup restoration regularly

## Cost Optimization

### Reserved Instances
```bash
# AWS Reserved Instance (1 year, all upfront)
aws ec2 purchase-reserved-instances-offering \
  --reserved-instances-offering-id offering-id \
  --instance-count 1
```

### Spot Instances (for non-production)
```bash
# AWS Spot Instance request
aws ec2 request-spot-instances \
  --spot-price "0.02" \
  --instance-count 1 \
  --type "one-time" \
  --launch-specification file://spot-spec.json
```

### Storage Optimization
- Use appropriate storage classes (gp3/pd-standard vs gp2/pd-ssd)
- Implement automated snapshot/lifecycle policies
- Monitor storage usage and clean up unnecessary data

## Architecture

The deployment creates a multi-service Docker environment:

- **Web Services:** User app, site, editor, route editor, internal API
- **VoIP Services:** OpenSIPS, RTP proxy, Asterisk, ARI apps, media monitor
- **Infrastructure:** Nginx proxy with Let's Encrypt, MySQL database, phpMyAdmin

## Configuration

### Main Variables (`vars/main.yml`)

| Variable | Description | Default |
|----------|-------------|---------|
| `deployment_domain` | Your domain name | `yourdomain.com` |
| `letsencrypt_email` | Email for SSL certificates | `admin@yourdomain.com` |
| `db_host` | Database host | `mysqldb` |
| `use_external_db` | Use external MySQL | `false` |
| `lineblocs_version` | Docker image version | `master` |

### DNS Requirements

Configure these A records to point to your server:
- `yourdomain.com`
- `app.yourdomain.com`
- `editor.yourdomain.com`
- `call-route-editor.yourdomain.com`
- `internals.yourdomain.com`
- `dbeditor.yourdomain.com`

## Deployment Options

### Option 1: Included MySQL Database
Default configuration includes MySQL container:
```bash
ansible-playbook -i inventory.ini deploy.yml
```

### Option 2: External MySQL Database
For production, use external MySQL:
```yaml
# In vars/main.yml
use_external_db: true
db_host: "your-external-db-host"
db_password: "your-db-password"
```

### Option 3: VoIP Only
Deploy only VoIP services:
```bash
ansible-playbook -i inventory.ini deploy.yml -e "voip_only=true"
```

## Complete Ansible Docker Management

### Automated Docker Compose Operations

The deployment now includes comprehensive Docker Compose management through Ansible:

- **Automated deployment**: Services are automatically started during deployment
- **Health checks**: Built-in service health verification
- **Error handling**: Graceful failure recovery and validation
- **Resource monitoring**: Track CPU, memory, and disk usage
- **Log management**: Centralized log viewing with error detection

### Key Features

1. **Idempotent Operations**: Run playbooks multiple times safely
2. **Health Verification**: Services are checked before and after operations
3. **Parallel Processing**: Optimized for performance with concurrent operations
4. **Environment Management**: Secure handling of environment variables
5. **Audit Trail**: All operations are logged and trackable

### Migration from Manual Commands

**Old Way (Manual):**
```bash
cd /opt/lineblocs
docker-compose up -d
docker-compose ps
docker-compose logs -f
docker-compose restart
docker-compose down
```

**New Way (Ansible):**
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

## Manual Deployment Steps

If you prefer manual deployment:

1. **Install Docker:**
   ```bash
   curl -fsSL https://get.docker.com -o get-docker.sh
   sudo sh get-docker.sh
   sudo usermod -aG docker $USER
   ```

2. **Clone and configure:**
   ```bash
   git clone https://github.com/Lineblocs/docker-deployment.git /opt/lineblocs
   cd /opt/lineblocs
   cp .env.example .env
   # Edit .env with your configuration
   ```

3. **Deploy (via Ansible):**
   ```bash
   ansible-playbook -i inventory.ini deploy.yml
   ```
   
   **Or with manual docker-compose:**
   ```bash
   docker-compose up -d
   # Or with included MySQL:
   docker-compose --profile include_mysql up -d
   ```

## Security Considerations

- Change default passwords in `vars/main.yml`
- Use strong `LINEBLOCS_KEY` for service authentication
- Configure firewall rules for VoIP ports (SIP: 5060, RTP: 10000-20000)
- Enable SSL/TLS for all services
- Regularly update Docker images

## Troubleshooting

### Common Issues

1. **DNS not resolving:**
   - Wait for DNS propagation (up to 24 hours)
   - Check DNS records with `dig yourdomain.com`

2. **SSL certificate issues:**
   - Ensure Let's Encrypt email is valid
   - Check nginx-proxy logs: `docker logs lineblocs-nginx-proxy`

3. **Database connection errors:**
   - Verify database credentials in `.env`
   - Check MySQL logs: `docker logs lineblocs-mysql`

4. **VoIP services not starting:**
   - Check network mode (host mode required for RTP)
   - Verify AMI/ARI credentials

### Logs and Debugging (via Ansible)

```bash
# View all service logs
ansible-playbook -i inventory.ini docker-compose-logs.yml

# View specific service logs
ansible-playbook -i inventory.ini docker-compose-logs.yml -e "service_name=asterisk"
ansible-playbook -i inventory.ini docker-compose-logs.yml -e "service_name=opensips"

# Check service status with health info
ansible-playbook -i inventory.ini docker-compose-status.yml

# Restart services with verification
ansible-playbook -i inventory.ini docker-compose-restart.yml
```

**Manual Docker Commands (for troubleshooting):**
```bash
# View all service logs
docker-compose logs -f

# View specific service logs
docker-compose logs asterisk
docker-compose logs opensips

# Check service status
docker-compose ps

# Restart services
docker-compose restart
```

## Backup and Recovery

### Database Backup (via Ansible)
```bash
# Check service status first
ansible-playbook -i inventory.ini docker-compose-status.yml

# Backup MySQL data (manual execution on server)
docker exec lineblocs-mysql mysqldump -u root -p lineblocs > lineblocs_backup.sql
docker exec lineblocs-mysql mysqldump -u root -p opensips > opensips_backup.sql
```

**Automated Backup Script Example:**
```yaml
---
- name: Automated Lineblocs Backup
  hosts: lineblocs_servers
  become: yes
  vars_files:
    - vars/main.yml
  
  tasks:
    - name: Create backup directory
      file:
        path: "{{ deployment_path }}/backups"
        state: directory
        mode: '0755'
    
    - name: Backup Lineblocs database
      command: >
        docker exec lineblocs-mysql mysqldump 
        -u {{ db_user }} 
        -p{{ db_password }} 
        {{ db_name }} 
        > {{ deployment_path }}/backups/lineblocs_$(date +%Y%m%d_%H%M%S).sql
      args:
        chdir: "{{ deployment_path }}"
    
    - name: Backup OpenSIPS database
      command: >
        docker exec lineblocs-mysql mysqldump 
        -u {{ db_user }} 
        -p{{ db_password }} 
        {{ db_opensips_database }} 
        > {{ deployment_path }}/backups/opensips_$(date +%Y%m%d_%H%M%S).sql
      args:
        chdir: "{{ deployment_path }}"
```

### Configuration Backup
```bash
# Backup configuration
cp /opt/lineblocs/.env /opt/lineblocs/.env.backup
```

## Updating

To update Lineblocs (recommended Ansible approach):

```bash
# Update deployment and restart services
ansible-playbook -i inventory.ini deploy.yml

# Or just restart services after manual updates
ansible-playbook -i inventory.ini docker-compose-restart.yml
```

**Manual Update Process:**
```bash
cd /opt/lineblocs
git pull
docker-compose pull
docker-compose up -d
```

## Support

- [Lineblocs Documentation](https://docs.lineblocs.com)
- [GitHub Issues](https://github.com/Lineblocs/docker-deployment/issues)
- [Community Forum](https://community.lineblocs.com)

## License

This project is licensed under the MIT License - see the LICENSE file for details.