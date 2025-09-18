# Lineblocs Docker Deployment - AI Agent Instructions

## Architecture Overview
This is a multi-service Docker orchestration for Lineblocs VoIP platform with distinct service layers:

**Web Layer**: `user_app`, `site`, `editor`, `route_editor`, `internals_api` - containerized web applications
**VoIP Layer**: `opensips`, `rtpproxy`, `asterisk`, `ari_apps`, `recordings_mngrs`, `media_monitor`, `carrier_monitor` - real-time communications stack
**Infrastructure**: `nginx-proxy` (reverse proxy with Let's Encrypt), `mysqldb` (optional MySQL), `phpmyadmin`

## Critical Workflows

### Environment Setup
- Copy `.env.example` to `.env` and configure: `LETSENCRYPT_EMAIL`, `DEPLOYMENT_DOMAIN`, database credentials
- For external DB: set `CONFIG_DB_HOST`, `CONFIG_DB_USER`, etc.
- For included MySQL: use `--profile include_mysql` flag

### DNS Requirements
Configure these subdomains to point to deployment server:
- `{{DEPLOYMENT_DOMAIN}}` (main site)
- `app.{{DEPLOYMENT_DOMAIN}}` (user application)
- `editor.{{DEPLOYMENT_DOMAIN}}` (flow designer)
- `call-route-editor.{{DEPLOYMENT_DOMAIN}}` (route editor)
- `internals.{{DEPLOYMENT_DOMAIN}}` (internal API)
- `dbeditor.{{DEPLOYMENT_DOMAIN}}` (phpMyAdmin)

### Deployment Commands
```bash
# Standard deployment
docker-compose up -d

# With included MySQL
docker-compose --profile include_mysql up -d

# VoIP-only services
docker-compose -f docker-compose-voip.yaml up -d
```

## Project Conventions

### Environment Variables
- `VERSION`: Controls Docker image tags (e.g., `lineblocs/app:${VERSION}`)
- `LINEBLOCS_KEY`: Shared authentication key across services
- `DEPLOYMENT_DOMAIN`: Base domain for all services
- Database vars prefixed with `CONFIG_DB_*`
- VoIP services use `network_mode: "host"` for RTP traffic

### Service Communication
- All services connect to `lineblocs` and `opensips` databases
- VoIP services use AMI/ARI protocols (Asterisk interfaces)
- Web services use `VIRTUAL_HOST` for nginx-proxy routing
- Database initialization via `mysql/dbinitial/*.sql` files

### File Structure Patterns
- `mysql/dbinitial/`: Database initialization scripts
- `mysql/conf/`: MySQL configuration files
- `certs/`, `acme/`, `vhost/`: SSL/TLS certificates and nginx configs
- `lineblocs/*/`: Service-specific directories (mostly empty, images pulled remotely)

### Database Schema
- `lineblocs` database: Main application data
- `opensips` database: VoIP/SIP routing data
- Both databases initialized on container startup via mounted SQL files

## Integration Points

### Cross-Service Dependencies
- All web services depend on `init` container completion
- VoIP services require database connectivity and proper network configuration
- nginx-proxy provides SSL termination and routing

### External Dependencies
- Let's Encrypt for automatic SSL certificates
- Docker socket mounting for nginx-proxy container discovery
- Host network mode for VoIP RTP traffic

### Monitoring/Debugging
- All services use JSON file logging with 100MB/5 file rotation
- phpMyAdmin available at `dbeditor.{{DEPLOYMENT_DOMAIN}}`
- Database connectivity critical for all services

## Common Tasks

### Adding New Services
1. Add service definition to `docker-compose.yaml`
2. Configure `VIRTUAL_HOST` and `LETSENCRYPT_HOST` for web services
3. Use `network_mode: "host"` for VoIP services requiring RTP
4. Ensure database connectivity if needed

### Database Updates
- Update schemas via `mysql/dbinitial/*.sql` files
- Reference https://github.com/Lineblocs/helm-chart/tree/main/database for latest schemas
- Restart MySQL container to apply initialization scripts

### SSL/TLS Management
- Automatic via nginx-proxy and acme-companion
- Certificates stored in `certs/` directory
- nginx configs in `vhost/` directory</content>
<parameter name="filePath">/Users/chintankanadia/Documents/Github/docker-deployment/.github/copilot-instructions.md