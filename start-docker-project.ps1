# DOCKERIZED MICROSERVICE ARCHITECTURE - AUTOMATIC STARTUP SCRIPT
# =============================================================

Write-Host "========================================" -ForegroundColor Green
Write-Host "DOCKERIZED MICROSERVICE ARCHITECTURE" -ForegroundColor Yellow
Write-Host "AUTOMATIC PROJECT STARTUP" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Yellow

Write-Host "`nStep 1: Checking Docker Desktop status..." -ForegroundColor Cyan

# Check if Docker Desktop is running
$dockerProcess = Get-Process -Name "Docker Desktop" -ErrorAction SilentlyContinue

if ($dockerProcess) {
    Write-Host "Docker Desktop is already running!" -ForegroundColor Green
} else {
    Write-Host "Starting Docker Desktop..." -ForegroundColor Yellow
    Start-Process "C:\Program Files\Docker\Docker\Docker Desktop.exe"
    
    # Wait for Docker Desktop to initialize
    Write-Host "Waiting for Docker Desktop to initialize..." -ForegroundColor Yellow
    $maxWait = 120  # Maximum wait time in seconds
    $waited = 0
    
    while ($waited -lt $maxWait) {
        try {
            docker info | Out-Null
            Write-Host "Docker Desktop is ready!" -ForegroundColor Green
            break
        } catch {
            Write-Host "Waiting for Docker daemon... ($($waited)s/$($maxWait)s)" -ForegroundColor Gray
            Start-Sleep 5
            $waited += 5
        }
    }
    
    if ($waited -ge $maxWait) {
        Write-Host "Docker Desktop failed to start within timeout period." -ForegroundColor Red
        Write-Host "Please start Docker Desktop manually and run this script again." -ForegroundColor Red
        exit 1
    }
}

Write-Host "`nStep 2: Building and starting services..." -ForegroundColor Cyan

# Change to project directory
Set-Location $PSScriptRoot

# Run docker-compose up --build
Write-Host "Running: docker-compose -f docker-compose-demo.yml up --build" -ForegroundColor White
docker-compose -f docker-compose-demo.yml up --build --detach

if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Failed to start services!" -ForegroundColor Red
    exit 1
}

Write-Host "`nStep 3: Verifying services are running..." -ForegroundColor Cyan

# Wait for services to be healthy
Write-Host "Waiting for services to be healthy..." -ForegroundColor Yellow
$servicesHealthy = $false
$maxWait = 60
$waited = 0

while (-not $servicesHealthy -and $waited -lt $maxWait) {
    try {
        $healthResponse = Invoke-RestMethod -Uri "http://localhost:8080/health" -Method Get -TimeoutSec 5
        if ($healthResponse.status -eq "UP") {
            $servicesHealthy = $true
            Write-Host "All services are healthy!" -ForegroundColor Green
            break
        }
    } catch {
        Write-Host "Waiting for API Gateway... ($($waited)s/$($maxWait)s)" -ForegroundColor Gray
        Start-Sleep 3
        $waited += 3
    }
}

if (-not $servicesHealthy) {
    Write-Host "Warning: Services may not be fully ready yet." -ForegroundColor Yellow
}

Write-Host "`nStep 4: Testing API endpoints..." -ForegroundColor Cyan

# Test all API endpoints
try {
    Write-Host "`nTesting Health Check:" -ForegroundColor White
    $health = Invoke-RestMethod -Uri "http://localhost:8080/health" -Method Get
    Write-Host "Status: $($health.status)" -ForegroundColor Green
    
    Write-Host "`nTesting Users API:" -ForegroundColor White
    $users = Invoke-RestMethod -Uri "http://localhost:8080/api/users" -Method Get
    Write-Host "Users: $($users.Count) users found" -ForegroundColor Green
    
    Write-Host "`nTesting Products API:" -ForegroundColor White
    $products = Invoke-RestMethod -Uri "http://localhost:8080/api/products" -Method Get
    Write-Host "Products: $($products.Count) products found" -ForegroundColor Green
    
} catch {
    Write-Host "Warning: API endpoints may still be starting up." -ForegroundColor Yellow
}

Write-Host "`n========================================" -ForegroundColor Green
Write-Host "PROJECT SUCCESSFULLY STARTED!" -ForegroundColor Yellow
Write-Host "========================================" -ForegroundColor Green

Write-Host "`nAccess Points:" -ForegroundColor Cyan
Write-Host "=============" -ForegroundColor Yellow
Write-Host "API Gateway: http://localhost:8080" -ForegroundColor White
Write-Host "Health Check: http://localhost:8080/health" -ForegroundColor White
Write-Host "Users API: http://localhost:8080/api/users" -ForegroundColor White
Write-Host "Products API: http://localhost:8080/api/products" -ForegroundColor White

Write-Host "`nDocker Desktop:" -ForegroundColor Cyan
Write-Host "=============" -ForegroundColor Yellow
Write-Host "Open Docker Desktop to view running containers" -ForegroundColor White
Write-Host "You should see 4 services running with green status" -ForegroundColor White

Write-Host "`nTo stop the project:" -ForegroundColor Cyan
Write-Host "==================" -ForegroundColor Yellow
Write-Host "docker-compose -f docker-compose-demo.yml down" -ForegroundColor White

Write-Host "`nProject is ready for demonstration!" -ForegroundColor Green
