# Dockerless Microservices Runner
# This script runs all services locally without Docker

Write-Host "Starting Dockerless Microservices..." -ForegroundColor Green

# Function to start a service in a new window
function Start-ServiceWindow($serviceName, $command, $arguments) {
    Write-Host "Starting $serviceName..." -ForegroundColor Yellow
    
    if ($arguments) {
        Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$PSScriptRoot\$serviceName'; $command $arguments"
    } else {
        Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$PSScriptRoot\$serviceName'; $command"
    }
    
    Start-Sleep 3
}

# Start User Service
Start-ServiceWindow "user-service" "npm" "install"
Start-ServiceWindow "user-service" "npm" "start"

# Start Product Service
Start-ServiceWindow "product-service" "pip" "install -r requirements.txt"
Start-ServiceWindow "product-service" "python" "app.py"

# Start Order Service
Start-ServiceWindow "order-service" "mvn" "spring-boot:run"

# Start API Gateway
Start-ServiceWindow "api-gateway" "npm" "install"
Start-ServiceWindow "api-gateway" "npm" "start"

Write-Host "All services starting in separate windows..." -ForegroundColor Green
Write-Host "API Gateway will be available at: http://localhost:8080" -ForegroundColor Cyan
Write-Host "Health check: http://localhost:8080/health" -ForegroundColor Cyan
Write-Host "API docs: http://localhost:8080/api/docs" -ForegroundColor Cyan
