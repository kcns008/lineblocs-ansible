# Cloud Deployment Quick Reference

## AWS EC2 Deployment

### Prerequisites
```bash
# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Configure AWS CLI
aws configure
```

### Quick Deploy
```bash
cd ansible
cp vars/aws.yml vars/main.yml  # Edit with your values
# Edit inventory.ini with your EC2 instance details
./deploy-aws.sh
```

### Key AWS Considerations
- Use Elastic IPs for static public IPs
- Configure Security Groups for VoIP ports (5060/5061, 10000-20000)
- Consider RDS for managed MySQL database
- Enable CloudWatch monitoring
- Use EBS for persistent storage

## Google Cloud Platform (GCP) Deployment

### Prerequisites
```bash
# Install gcloud CLI
curl https://sdk.cloud.google.com | bash
exec -l $SHELL

# Initialize
gcloud init
```

### Quick Deploy
```bash
cd ansible
cp vars/gcp.yml vars/main.yml  # Edit with your values
# Edit inventory.ini with your VM details
./deploy.sh
```

### Key GCP Considerations
- Use Cloud SQL for managed MySQL
- Configure VPC firewall rules for VoIP traffic
- Enable Cloud Monitoring and Logging
- Use Cloud DNS for domain management
- Consider Cloud Load Balancing for HA

## Microsoft Azure Deployment

### Prerequisites
```bash
# Install Azure CLI
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Login
az login
```

### Quick Deploy
```bash
cd ansible
cp vars/azure.yml vars/main.yml  # Edit with your values
# Edit inventory.ini with your VM details
./deploy.sh
```

### Key Azure Considerations
- Use Azure Database for MySQL for managed database
- Configure NSG (Network Security Groups) for VoIP ports
- Enable Azure Monitor and Application Insights
- Use Azure DNS for domain management
- Consider Azure Load Balancer for HA

## Linode Deployment

### Prerequisites
```bash
# Install Linode CLI
pip install linode-cli

# Configure
linode-cli configure
```

### Quick Deploy
```bash
cd ansible
cp vars/linode.yml vars/main.yml  # Edit with your values
# Edit inventory.ini with your Linode details
./deploy.sh
```

### Key Linode Considerations
- Linode doesn't offer managed MySQL - use included container
- Configure Cloud Firewall for security
- Use Linode DNS Manager for domains
- Consider Linode Managed Databases (external MySQL)
- Monitor with Linode Longview or external tools

## Common Cloud Networking Requirements

### Required Ports (open to 0.0.0.0/0 or specific IPs)
- **22** (SSH) - restrict to your IP for security
- **80** (HTTP) - for Let's Encrypt and redirects
- **443** (HTTPS) - for web access
- **5060** (SIP TCP/UDP) - for VoIP signaling
- **5061** (SIP TLS) - for secure VoIP signaling
- **10000-20000** (RTP UDP) - for VoIP media streams

### DNS Records Required
```
A     yourdomain.com           -> YOUR_PUBLIC_IP
A     app.yourdomain.com       -> YOUR_PUBLIC_IP
A     editor.yourdomain.com    -> YOUR_PUBLIC_IP
A     call-route-editor.yourdomain.com -> YOUR_PUBLIC_IP
A     internals.yourdomain.com -> YOUR_PUBLIC_IP
A     dbeditor.yourdomain.com   -> YOUR_PUBLIC_IP
```

## Cost Optimization Tips

### AWS
- Use Reserved Instances for steady workloads
- Consider Spot Instances for development/testing
- Use gp3 EBS volumes (better performance/cost than gp2)
- Enable Cost Allocation Tags

### GCP
- Use Committed Use Contracts for discounts
- Choose appropriate machine types (E2 for general, N2 for compute)
- Use regional disks for better performance
- Enable committed use discounts

### Azure
- Use Reserved VM Instances
- Choose B-series for development, D-series for production
- Use Azure Hybrid Benefit if applicable
- Enable Azure Advisor recommendations

### Linode
- Choose appropriate plans based on resource needs
- Use Linode's backup service or implement your own
- Monitor usage to avoid over-provisioning