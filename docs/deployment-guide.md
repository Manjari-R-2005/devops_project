# Deployment Guide

## Production Deployment Steps

### 1. Environment Preparation

#### Server Requirements
- **CPU**: Minimum 2 cores, recommended 4 cores
- **Memory**: Minimum 4GB RAM, recommended 8GB
- **Storage**: Minimum 20GB free space
- **OS**: Ubuntu 20.04+ / CentOS 8+ / RHEL 8+

#### Install Docker and Docker Compose

```bash
# Update system packages
sudo apt update && sudo apt upgrade -y

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Add user to docker group
sudo usermod -aG docker $USER

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verify installation
docker --version
docker-compose --version
```

### 2. Application Deployment

#### Clone and Prepare Code
```bash
# Clone repository
git clone <repository-url>
cd devops-project

# Create environment file
cat > .env << EOF
# Environment Configuration
NODE_ENV=production
COMPOSE_PROJECT_NAME=microservices

# Service URLs
USER_SERVICE_URL=http://user-service:3001
PRODUCT_SERVICE_URL=http://product-service:3002
ORDER_SERVICE_URL=http://order-service:3003

# External Database (if using)
# DB_HOST=localhost
# DB_PORT=5432
# DB_NAME=microservices
# DB_USER=admin
# DB_PASSWORD=password
EOF
```

#### Production Docker Compose
```bash
# Create production compose file
cat > docker-compose.prod.yml << 'EOF'
version: '3.8'

services:
  user-service:
    build:
      context: ./user-service
      dockerfile: Dockerfile
    environment:
      - NODE_ENV=production
      - PORT=3001
    networks:
      - microservices-network
    restart: always
    deploy:
      resources:
        limits:
          memory: 512M
        reservations:
          memory: 256M
    healthcheck:
      test: ["CMD", "node", "-e", "require('http').get('http://localhost:3001/health', (res) => { process.exit(res.statusCode === 200 ? 0 : 1) })"]
      interval: 30s
      timeout: 10s
      retries: 3

  product-service:
    build:
      context: ./product-service
      dockerfile: Dockerfile
    environment:
      - FLASK_ENV=production
      - PORT=3002
    networks:
      - microservices-network
    restart: always
    deploy:
      resources:
        limits:
          memory: 512M
        reservations:
          memory: 256M
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:3002/health')"]
      interval: 30s
      timeout: 10s
      retries: 3

  order-service:
    build:
      context: ./order-service
      dockerfile: Dockerfile
    environment:
      - SPRING_PROFILES_ACTIVE=production
    networks:
      - microservices-network
    restart: always
    deploy:
      resources:
        limits:
          memory: 1G
        reservations:
          memory: 512M
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:3003/api/orders/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  api-gateway:
    build:
      context: ./api-gateway
      dockerfile: Dockerfile
    environment:
      - NODE_ENV=production
      - PORT=8080
      - USER_SERVICE_URL=http://user-service:3001
      - PRODUCT_SERVICE_URL=http://product-service:3002
      - ORDER_SERVICE_URL=http://order-service:3003
    networks:
      - microservices-network
    restart: always
    depends_on:
      user-service:
        condition: service_healthy
      product-service:
        condition: service_healthy
      order-service:
        condition: service_healthy
    deploy:
      resources:
        limits:
          memory: 512M
        reservations:
          memory: 256M

  nginx:
    image: nginx:alpine
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./docker/nginx.prod.conf:/etc/nginx/nginx.conf:ro
      - ./docker/ssl:/etc/nginx/ssl:ro
    networks:
      - microservices-network
    restart: always
    depends_on:
      - api-gateway

networks:
  microservices-network:
    driver: bridge
    ipam:
      config:
        - subnet: 172.20.0.0/16
EOF
```

### 3. SSL/TLS Configuration

#### Generate SSL Certificates (Let's Encrypt)
```bash
# Install Certbot
sudo apt install certbot python3-certbot-nginx

# Generate certificates
sudo certbot --nginx -d yourdomain.com

# Copy certificates to project
sudo mkdir -p docker/ssl
sudo cp /etc/letsencrypt/live/yourdomain.com/fullchain.pem docker/ssl/
sudo cp /etc/letsencrypt/live/yourdomain.com/privkey.pem docker/ssl/
sudo chown -R $USER:$USER docker/ssl/
```

#### Production Nginx Configuration
```bash
cat > docker/nginx.prod.conf << 'EOF'
events {
    worker_connections 1024;
}

http {
    upstream api_gateway {
        server api-gateway:8080;
    }

    # HTTP to HTTPS redirect
    server {
        listen 80;
        server_name yourdomain.com;
        return 301 https://$server_name$request_uri;
    }

    # HTTPS server
    server {
        listen 443 ssl http2;
        server_name yourdomain.com;
        
        ssl_certificate /etc/nginx/ssl/fullchain.pem;
        ssl_certificate_key /etc/nginx/ssl/privkey.pem;
        
        ssl_protocols TLSv1.2 TLSv1.3;
        ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384;
        ssl_prefer_server_ciphers off;
        
        gzip on;
        gzip_vary on;
        gzip_min_length 1024;
        gzip_types text/plain text/css application/json application/javascript text/xml application/xml application/xml+rss text/javascript;

        location / {
            proxy_pass http://api_gateway;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            
            proxy_connect_timeout 30s;
            proxy_send_timeout 30s;
            proxy_read_timeout 30s;
        }

        location /health {
            access_log off;
            return 200 "healthy\n";
            add_header Content-Type text/plain;
        }

        add_header X-Frame-Options "SAMEORIGIN" always;
        add_header X-XSS-Protection "1; mode=block" always;
        add_header X-Content-Type-Options "nosniff" always;
        add_header Referrer-Policy "no-referrer-when-downgrade" always;
        add_header Content-Security-Policy "default-src 'self' http: https: data: blob: 'unsafe-inline'" always;
    }
}
EOF
```

### 4. Deployment Commands

```bash
# Build and start services
docker-compose -f docker-compose.prod.yml up --build -d

# Check service status
docker-compose -f docker-compose.prod.yml ps

# View logs
docker-compose -f docker-compose.prod.yml logs -f

# Scale services
docker-compose -f docker-compose.prod.yml up --scale user-service=3 --scale product-service=2
```

### 5. Monitoring and Logging

#### Setup Monitoring
```bash
# Create monitoring directory
mkdir -p monitoring

# Create docker-compose.monitoring.yml
cat > monitoring/docker-compose.monitoring.yml << 'EOF'
version: '3.8'

services:
  prometheus:
    image: prom/prometheus:latest
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml
    networks:
      - microservices-network

  grafana:
    image: grafana/grafana:latest
    ports:
      - "3000:3000"
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin
    volumes:
      - grafana-storage:/var/lib/grafana
    networks:
      - microservices-network

  node-exporter:
    image: prom/node-exporter:latest
    ports:
      - "9100:9100"
    networks:
      - microservices-network

networks:
  microservices-network:
    external: true

volumes:
  grafana-storage:
EOF
```

### 6. Backup and Recovery

#### Backup Script
```bash
cat > backup.sh << 'EOF'
#!/bin/bash

BACKUP_DIR="/backup/microservices"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="$BACKUP_DIR/backup_$DATE.tar.gz"

# Create backup directory
mkdir -p $BACKUP_DIR

# Stop services
docker-compose -f docker-compose.prod.yml down

# Create backup
tar -czf $BACKUP_FILE \
    docker-compose.prod.yml \
    .env \
    docker/ \
    user-service/ \
    product-service/ \
    order-service/ \
    api-gateway/

# Start services
docker-compose -f docker-compose.prod.yml up -d

echo "Backup created: $BACKUP_FILE"

# Cleanup old backups (keep last 7 days)
find $BACKUP_DIR -name "backup_*.tar.gz" -mtime +7 -delete
EOF

chmod +x backup.sh
```

### 7. Automation Scripts

#### Deployment Script
```bash
cat > deploy.sh << 'EOF'
#!/bin/bash

set -e

echo "Starting deployment..."

# Pull latest code
git pull origin main

# Build new images
docker-compose -f docker-compose.prod.yml build --no-cache

# Stop old containers
docker-compose -f docker-compose.prod.yml down

# Start new containers
docker-compose -f docker-compose.prod.yml up -d

# Wait for health checks
echo "Waiting for services to be healthy..."
sleep 30

# Check health
if curl -f http://localhost/health; then
    echo "Deployment successful!"
else
    echo "Deployment failed - rolling back..."
    docker-compose -f docker-compose.prod.yml down
    # Add rollback logic here
    exit 1
fi
EOF

chmod +x deploy.sh
```

### 8. Security Hardening

#### Security Checklist
- [ ] Change default passwords
- [ ] Configure firewall (UFW)
- [ ] Set up fail2ban
- [ ] Regular security updates
- [ ] Monitor access logs
- [ ] Implement rate limiting

#### Firewall Configuration
```bash
# Configure UFW
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
```

### 9. Performance Optimization

#### Docker Optimization
- Use multi-stage builds
- Optimize Docker layer caching
- Set appropriate resource limits
- Use .dockerignore files

#### Application Optimization
- Implement caching (Redis)
- Database connection pooling
- Enable compression
- CDN integration

### 10. Troubleshooting

#### Common Issues and Solutions

1. **Services Not Starting**
   ```bash
   # Check logs
   docker-compose -f docker-compose.prod.yml logs [service-name]
   
   # Check resource usage
   docker stats
   ```

2. **Network Connectivity Issues**
   ```bash
   # Test network connectivity
   docker-compose -f docker-compose.prod.yml exec user-service ping product-service
   ```

3. **SSL Certificate Issues**
   ```bash
   # Check certificate validity
   openssl x509 -in docker/ssl/fullchain.pem -text -noout
   ```

This deployment guide provides a comprehensive approach to deploying the microservices architecture in a production environment with security, monitoring, and automation considerations.
