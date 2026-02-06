# ============================================
# Docker PostgreSQL Setup Script
# ============================================

Write-Host "`n🐳 Praachurjo Docker Database Setup" -ForegroundColor Cyan
Write-Host "====================================`n" -ForegroundColor Cyan

# Check if Docker is installed
Write-Host "Checking Docker installation..." -ForegroundColor Yellow
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "❌ Error: Docker is not installed" -ForegroundColor Red
    Write-Host "`nPlease install Docker Desktop:" -ForegroundColor Yellow
    Write-Host "https://www.docker.com/products/docker-desktop/`n" -ForegroundColor White
    exit 1
}

Write-Host "✅ Docker found`n" -ForegroundColor Green

# Check if Docker is running
Write-Host "Checking if Docker is running..." -ForegroundColor Yellow
$dockerInfo = docker info 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Docker is not running. Please start Docker Desktop.`n" -ForegroundColor Red
    exit 1
}

Write-Host "✅ Docker is running`n" -ForegroundColor Green

# Check if docker-compose.yml exists
if (-not (Test-Path "docker-compose.yml")) {
    Write-Host "❌ docker-compose.yml not found in backend folder`n" -ForegroundColor Red
    exit 1
}

# Stop existing containers
Write-Host "Stopping existing containers..." -ForegroundColor Yellow
docker-compose down 2>$null

# Ask if user wants to remove volumes
Write-Host "`nRemove existing database data? (y/N): " -ForegroundColor Yellow -NoNewline
$removeVolumes = Read-Host
if ($removeVolumes -eq 'y' -or $removeVolumes -eq 'Y') {
    Write-Host "Removing volumes..." -ForegroundColor Yellow
    docker-compose down -v
    Write-Host "✅ Volumes removed" -ForegroundColor Green
}

# Start containers
Write-Host "`nStarting PostgreSQL container..." -ForegroundColor Yellow
docker-compose up -d

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Failed to start containers`n" -ForegroundColor Red
    exit 1
}

Write-Host "✅ Containers started`n" -ForegroundColor Green

# Wait for PostgreSQL to be ready
Write-Host "Waiting for PostgreSQL to be ready..." -ForegroundColor Yellow
$maxAttempts = 30
$attempt = 0
$isReady = $false

while ($attempt -lt $maxAttempts -and -not $isReady) {
    $attempt++
    Start-Sleep -Seconds 1
    $healthCheck = docker exec praachurjo-postgres pg_isready -U postgres 2>$null
    if ($LASTEXITCODE -eq 0) {
        $isReady = $true
    }
    Write-Host "." -NoNewline
}

Write-Host ""

if (-not $isReady) {
    Write-Host "❌ PostgreSQL did not start in time`n" -ForegroundColor Red
    exit 1
}

Write-Host "✅ PostgreSQL is ready`n" -ForegroundColor Green

# Check if schema is loaded
Write-Host "Verifying schema..." -ForegroundColor Yellow
$tableCount = docker exec praachurjo-postgres psql -U postgres -d praachurjo_db -t -c "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE';" 2>$null

if ($tableCount -and $tableCount.Trim() -gt 0) {
    Write-Host "✅ Schema loaded automatically (tables: $($tableCount.Trim()))" -ForegroundColor Green
} else {
    Write-Host "⚠️  Schema not loaded, loading manually..." -ForegroundColor Yellow
    Get-Content database/schema.sql | docker exec -i praachurjo-postgres psql -U postgres -d praachurjo_db
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Schema loaded successfully" -ForegroundColor Green
    } else {
        Write-Host "❌ Schema loading failed" -ForegroundColor Red
    }
}

# Display container status
Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "📊 Container Status" -ForegroundColor Cyan
Write-Host "================================`n" -ForegroundColor Cyan
docker ps --filter "name=praachurjo" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"

# Display connection info
Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "🔗 Connection Information" -ForegroundColor Cyan
Write-Host "================================`n" -ForegroundColor Cyan
Write-Host "PostgreSQL:" -ForegroundColor Yellow
Write-Host "  Host:     localhost" -ForegroundColor White
Write-Host "  Port:     5432" -ForegroundColor White
Write-Host "  Database: praachurjo_db" -ForegroundColor White
Write-Host "  User:     postgres" -ForegroundColor White
Write-Host "  Password: postgres123" -ForegroundColor White

Write-Host "`npgAdmin (Web UI):" -ForegroundColor Yellow
Write-Host "  URL:      http://localhost:5050" -ForegroundColor White
Write-Host "  Email:    admin@praachurjo.com" -ForegroundColor White
Write-Host "  Password: admin123" -ForegroundColor White

Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "✅ Setup Complete!" -ForegroundColor Green
Write-Host "================================`n" -ForegroundColor Cyan

Write-Host "Useful commands:" -ForegroundColor Yellow
Write-Host "  View logs:      docker-compose logs -f" -ForegroundColor White
Write-Host "  Stop:           docker-compose stop" -ForegroundColor White
Write-Host "  Start:          docker-compose start" -ForegroundColor White
Write-Host "  Remove:         docker-compose down" -ForegroundColor White
Write-Host "  Remove + data:  docker-compose down -v" -ForegroundColor White
Write-Host "  Access psql:    docker exec -it praachurjo-postgres psql -U postgres -d praachurjo_db" -ForegroundColor White

Write-Host "`nNext steps:" -ForegroundColor Yellow
Write-Host "1. Update backend/.env with connection info above" -ForegroundColor White
Write-Host "2. Run: npm install (if not done)" -ForegroundColor White
Write-Host "3. Run: npm start`n" -ForegroundColor White
