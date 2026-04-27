# Dockerized Microservice Architecture

A comprehensive microservices application demonstrating containerization, service communication, and orchestration using Docker and Docker Compose.

## Architecture Overview

This project consists of four main microservices:

1. **User Service** (Node.js/Express) - User management operations
2. **Product Service** (Python/Flask) - Product catalog management
3. **Order Service** (Java/Spring Boot) - Order processing and management
4. **API Gateway** (Node.js) - Single entry point for all microservices

## Project Structure

```
devops-project/
├── user-service/          # Node.js user management service
├── product-service/       # Python Flask product service
├── order-service/         # Java Spring Boot order service
├── api-gateway/          # Node.js API Gateway
├── docker/               # Docker configuration files
├── docs/                 # Documentation
├── docker-compose.yml    # Docker Compose orchestration
└── README.md            # This file
```

## Services Details

### User Service (Port 3001)
- **Technology**: Node.js + Express
- **Endpoints**:
  - `GET /users` - Get all users
  - `GET /users/:id` - Get user by ID
  - `POST /users` - Create new user
  - `PUT /users/:id` - Update user
  - `DELETE /users/:id` - Delete user
  - `GET /health` - Health check

### Product Service (Port 3002)
- **Technology**: Python + Flask
- **Endpoints**:
  - `GET /products` - Get all products
  - `GET /products/:id` - Get product by ID
  - `POST /products` - Create new product
  - `PUT /products/:id` - Update product
  - `DELETE /products/:id` - Delete product
  - `GET /health` - Health check

### Order Service (Port 3003)
- **Technology**: Java + Spring Boot
- **Endpoints**:
  - `GET /api/orders` - Get all orders
  - `GET /api/orders/:id` - Get order by ID
  - `POST /api/orders` - Create new order
  - `PUT /api/orders/:id` - Update order
  - `DELETE /api/orders/:id` - Delete order
  - `GET /api/orders/health` - Health check

### API Gateway (Port 8080)
- **Technology**: Node.js + Express + http-proxy-middleware
- **Endpoints**:
  - `GET /health` - Gateway health check
  - `GET /health/services` - All services health status
  - `GET /api/docs` - API documentation
  - `/api/users/*` - Routes to User Service
  - `/api/products/*` - Routes to Product Service
  - `/api/orders/*` - Routes to Order Service

## Prerequisites

Before running this project, ensure you have installed:

1. **Docker** (version 20.10 or later)
2. **Docker Compose** (version 2.0 or later)
3. **Git** (for cloning)

## Quick Start

### Step 1: Clone the Repository
```bash
git clone <repository-url>
cd devops-project
```

### Step 2: Build and Start All Services
```bash
docker-compose up --build
```

### Step 3: Verify Services are Running
Open your browser or use curl to test:

```bash
# Gateway health check
curl http://localhost:8080/health

# All services health
curl http://localhost:8080/health/services

# API documentation
curl http://localhost:8080/api/docs
```

### Step 4: Test the APIs

#### Create a User
```bash
curl -X POST http://localhost:8080/api/users \
  -H "Content-Type: application/json" \
  -d '{"name": "Alice Johnson", "email": "alice@example.com"}'
```

#### Create a Product
```bash
curl -X POST http://localhost:8080/api/products \
  -H "Content-Type: application/json" \
  -d '{"name": "Tablet", "description": "10-inch tablet", "price": 299.99, "stock": 25}'
```

#### Create an Order
```bash
curl -X POST http://localhost:8080/api/orders \
  -H "Content-Type: application/json" \
  -d '{"userId": "user-id-here", "productId": "product-id-here", "quantity": 2, "totalAmount": 599.98}'
```

## Manual Step-by-Step Procedures

### Phase 1: Environment Setup

1. **Install Docker Desktop**
   - Download from https://www.docker.com/products/docker-desktop
   - Follow installation instructions for your OS
   - Verify installation: `docker --version`

2. **Install Docker Compose**
   - Usually included with Docker Desktop
   - Verify: `docker-compose --version`

### Phase 2: Project Setup

3. **Create Project Directory Structure**
   ```bash
   mkdir devops-project
   cd devops-project
   mkdir user-service product-service order-service api-gateway docker docs
   ```

4. **Set Up Each Service**
   - Navigate to each service directory
   - Create the respective application files
   - Create Dockerfile for each service

### Phase 3: Containerization

5. **Build Individual Docker Images**
   ```bash
   # Build User Service
   cd user-service
   docker build -t user-service:latest .
   
   # Build Product Service
   cd ../product-service
   docker build -t product-service:latest .
   
   # Build Order Service
   cd ../order-service
   docker build -t order-service:latest .
   
   # Build API Gateway
   cd ../api-gateway
   docker build -t api-gateway:latest .
   ```

6. **Test Individual Containers**
   ```bash
   # Test User Service
   docker run -p 3001:3001 user-service:latest
   
   # Test Product Service
   docker run -p 3002:3002 product-service:latest
   
   # Test Order Service
   docker run -p 3003:3003 order-service:latest
   
   # Test API Gateway
   docker run -p 8080:8080 api-gateway:latest
   ```

### Phase 4: Orchestration

7. **Create Docker Compose Configuration**
   - Create `docker-compose.yml` file
   - Define all services with proper networking
   - Configure health checks and dependencies

8. **Set Up Load Balancer** (Optional)
   - Create nginx configuration in `docker/nginx.conf`
   - Add nginx service to docker-compose.yml

### Phase 5: Deployment and Testing

9. **Start Complete Application**
   ```bash
   docker-compose up --build
   ```

10. **Verify Service Communication**
    - Test API Gateway routing
    - Verify inter-service communication
    - Check health endpoints

11. **Monitor and Scale**
    ```bash
    # View logs
    docker-compose logs -f
    
    # Scale services
    docker-compose up --scale user-service=2 --scale product-service=2
    ```

## Development Workflow

### Running Services Individually

#### User Service
```bash
cd user-service
npm install
npm run dev
```

#### Product Service
```bash
cd product-service
pip install -r requirements.txt
python app.py
```

#### Order Service
```bash
cd order-service
mvn spring-boot:run
```

#### API Gateway
```bash
cd api-gateway
npm install
npm run dev
```

### Docker Commands

```bash
# Build all services
docker-compose build

# Start services in background
docker-compose up -d

# Stop services
docker-compose down

# View logs
docker-compose logs -f [service-name]

# Execute command in container
docker-compose exec [service-name] sh

# Monitor resource usage
docker stats
```

## Monitoring and Debugging

### Health Checks
All services include health check endpoints:
- Gateway: `GET http://localhost:8080/health`
- User Service: `GET http://localhost:8080/api/users/health`
- Product Service: `GET http://localhost:8080/api/products/health`
- Order Service: `GET http://localhost:8080/api/orders/health`

### Logs
```bash
# View all logs
docker-compose logs

# Follow logs for specific service
docker-compose logs -f user-service

# View recent logs
docker-compose logs --tail=100
```

### Troubleshooting Common Issues

1. **Port Conflicts**
   - Check if ports are already in use
   - Modify ports in docker-compose.yml if needed

2. **Service Dependencies**
   - Ensure all services are healthy before testing
   - Check service health endpoints

3. **Network Issues**
   - Verify Docker network configuration
   - Check service discovery settings

## Production Considerations

### Security
- All services run as non-root users
- Implemented security headers in Nginx
- Environment variables for sensitive configuration

### Performance
- Health checks for automatic recovery
- Load balancing through Nginx
- Resource limits can be added to docker-compose.yml

### Scalability
- Services can be scaled horizontally
- Stateless design for easy scaling
- External database integration for persistence

## API Testing Examples

### Using curl

```bash
# Get all users
curl http://localhost:8080/api/users

# Create a user
curl -X POST http://localhost:8080/api/users \
  -H "Content-Type: application/json" \
  -d '{"name": "John Doe", "email": "john@example.com"}'

# Get all products
curl http://localhost:8080/api/products

# Create a product
curl -X POST http://localhost:8080/api/products \
  -H "Content-Type: application/json" \
  -d '{"name": "Laptop", "description": "Gaming laptop", "price": 1499.99, "stock": 10}'

# Get all orders
curl http://localhost:8080/api/orders

# Create an order
curl -X POST http://localhost:8080/api/orders \
  -H "Content-Type: application/json" \
  -d '{"userId": "user-id", "productId": "product-id", "quantity": 1, "totalAmount": 1499.99}'
```

## Cleanup

To remove all containers, networks, and images:

```bash
# Stop and remove containers
docker-compose down

# Remove volumes
docker-compose down -v

# Remove images
docker-compose down --rmi all
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License.
