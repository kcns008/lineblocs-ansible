#!/bin/bash
# Lineblocs AWS EC2 Deployment Script
# This script helps deploy Lineblocs to AWS Ubuntu EC2 instances

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}Lineblocs AWS EC2 Deployment Script${NC}"
echo "===================================="

# Check prerequisites
echo -e "${BLUE}Checking prerequisites...${NC}"

# Check if ansible is installed
if ! command -v ansible &> /dev/null; then
    echo -e "${RED}Ansible is not installed. Please install it first:${NC}"
    echo "Ubuntu/Debian: sudo apt update && sudo apt install ansible"
    echo "macOS: brew install ansible"
    echo "pip: pip install ansible"
    exit 1
fi

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo -e "${YELLOW}AWS CLI not found. Installing...${NC}"
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip awscliv2.zip
    sudo ./aws/install
    rm -rf aws awscliv2.zip
fi

# Check AWS configuration
if ! aws sts get-caller-identity &> /dev/null; then
    echo -e "${RED}AWS CLI is not configured. Please run:${NC}"
    echo "aws configure"
    echo "or set AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY, and AWS_DEFAULT_REGION environment variables"
    exit 1
fi

# Check if inventory is configured
if ! grep -q "ansible_host" inventory.ini; then
    echo -e "${YELLOW}Warning: No servers configured in inventory.ini${NC}"
    echo "Please edit inventory.ini and add your AWS EC2 instance details"
    echo "Example:"
    echo "[lineblocs_servers]"
    echo "lineblocs-ec2 ansible_host=54.123.45.67 ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/aws-key.pem"
    exit 1
fi

# Check if variables are configured
if grep -q "yourdomain.com" vars/main.yml; then
    echo -e "${YELLOW}Warning: Default domain configuration detected${NC}"
    echo "Please edit vars/main.yml with your actual domain and configuration"
fi

# AWS-specific checks
echo -e "${BLUE}Performing AWS-specific checks...${NC}"

# Check if EC2 instances are running
echo "Checking EC2 instance status..."
INVENTORY_HOSTS=$(grep "ansible_host=" inventory.ini | sed 's/.*ansible_host=\([0-9.]*\).*/\1/')
for host in $INVENTORY_HOSTS; do
    echo "Checking instance: $host"
    if ! nc -z -w5 $host 22 2>/dev/null; then
        echo -e "${RED}Cannot connect to SSH on $host. Please check:${NC}"
        echo "1. Security group allows SSH (port 22) from your IP"
        echo "2. Instance is running"
        echo "3. SSH key is correct"
        exit 1
    fi
done

# Check Route53 if domain is configured
if ! grep -q "yourdomain.com" vars/main.yml; then
    DOMAIN=$(grep "deployment_domain:" vars/main.yml | cut -d'"' -f2)
    if [ ! -z "$DOMAIN" ]; then
        echo "Checking Route53 for domain: $DOMAIN"
        HOSTED_ZONE=$(aws route53 list-hosted-zones --query "HostedZones[?Name=='${DOMAIN}.'].Id" --output text)
        if [ -z "$HOSTED_ZONE" ]; then
            echo -e "${YELLOW}Warning: No Route53 hosted zone found for $DOMAIN${NC}"
            echo "You may need to create a hosted zone or configure DNS manually"
        fi
    fi
fi

echo -e "${GREEN}Prerequisites check completed!${NC}"
echo ""

# Display AWS-specific information
echo -e "${BLUE}AWS Deployment Information:${NC}"
echo "=============================="
echo "• Ensure your EC2 security group allows:"
echo "  - SSH (22) from your IP"
echo "  - HTTP (80) and HTTPS (443) from anywhere"
echo "  - SIP (5060/5061) from anywhere (for VoIP)"
echo "  - RTP (10000-20000) from anywhere (for VoIP)"
echo "  - MySQL (3306) if using external database"
echo ""
echo "• Consider using Elastic IP for static IP address"
echo "• Enable CloudWatch monitoring on your EC2 instances"
echo "• Configure EBS volumes for data persistence"
echo ""

read -p "Press Enter to continue with deployment..."

echo "Starting Lineblocs deployment on AWS EC2..."
echo ""

# Run the Ansible playbook
ansible-playbook -i inventory.ini deploy.yml

echo ""
echo -e "${GREEN}AWS EC2 Deployment completed!${NC}"
echo ""
echo "Next steps:"
echo "1. Configure Route53 DNS records to point to your EC2 instance"
echo "2. Update security groups if needed"
echo "3. Consider setting up:"
echo "   - Elastic Load Balancer for high availability"
echo "   - RDS for managed database"
echo "   - CloudWatch alarms for monitoring"
echo "   - EBS snapshots for backups"
echo ""
echo "4. Access your Lineblocs installation:"
echo "   - Main site: https://$DOMAIN"
echo "   - User app: https://app.$DOMAIN"
echo "   - Database admin: https://dbeditor.$DOMAIN"