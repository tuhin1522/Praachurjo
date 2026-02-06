# ============================================
# PostgreSQL Database Setup Script
# ============================================

Write-Host "`nPraachurjo Database Setup" -ForegroundColor Cyan
Write-Host "================================`n" -ForegroundColor Cyan

# Check if psql is available
Write-Host "Checking PostgreSQL installation..." -ForegroundColor Yellow
if (-not (Get-Command psql -ErrorAction SilentlyContinue)) {
    Write-Host "Error: PostgreSQL is not installed or not in PATH" -ForegroundColor Red
    Write-Host "`nPlease install PostgreSQL first:" -ForegroundColor Yellow
    Write-Host "1. Download from: https://www.postgresql.org/download/windows/" -ForegroundColor White
    Write-Host "2. Or use Docker: docker-compose up -d" -ForegroundColor White
    Write-Host "3. See SETUP_GUIDE.md for detailed instructions`n" -ForegroundColor White
    exit 1
}

Write-Host "PostgreSQL found`n" -ForegroundColor Green

# Prompt for password
Write-Host "Enter PostgreSQL password for user 'postgres':" -ForegroundColor Yellow
$env:PGPASSWORD = Read-Host -AsSecureString | ConvertFrom-SecureString -AsPlainText

# Check connection
Write-Host "`nTesting connection..." -ForegroundColor Yellow
$testConnection = psql -U postgres -c "SELECT version();" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Connection failed. Please check your password and ensure PostgreSQL is running." -ForegroundColor Red
    exit 1
}
Write-Host "Connection successful`n" -ForegroundColor Green

# Drop database if exists (optional)
Write-Host "Do you want to drop existing database if it exists? (y/N): " -ForegroundColor Yellow -NoNewline
$dropDb = Read-Host
if ($dropDb -eq 'y' -or $dropDb -eq 'Y') {
    Write-Host "Dropping database..." -ForegroundColor Yellow
    psql -U postgres -c "DROP DATABASE IF EXISTS praachurjo_db;" 2>$null
}

# Create database
Write-Host "Creating database 'praachurjo_db'..." -ForegroundColor Yellow
$createDb = psql -U postgres -c "CREATE DATABASE praachurjo_db;" 2>&1
if ($LASTEXITCODE -eq 0 -or $createDb -like "*already exists*") {
    Write-Host "Database ready" -ForegroundColor Green
} else {
    Write-Host "Database might already exist or error occurred" -ForegroundColor Yellow
}

# Load schema
Write-Host "`nLoading database schema..." -ForegroundColor Yellow
psql -U postgres -d praachurjo_db -f database/schema.sql
if ($LASTEXITCODE -eq 0) {
    Write-Host "Schema loaded successfully" -ForegroundColor Green
} else {
    Write-Host "Schema loading failed" -ForegroundColor Red
    exit 1
}

# Ask about seed data
Write-Host "`nDo you want to load sample/seed data? (Y/n): " -ForegroundColor Yellow -NoNewline
$loadSeed = Read-Host
if ($loadSeed -ne 'n' -and $loadSeed -ne 'N') {
    Write-Host "Loading seed data..." -ForegroundColor Yellow
    psql -U postgres -d praachurjo_db -f database/seed.sql
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Seed data loaded successfully" -ForegroundColor Green
    } else {
        Write-Host "Seed data loading failed or already exists" -ForegroundColor Yellow
    }
}

# Display summary
Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "Database Summary" -ForegroundColor Cyan
Write-Host "================================`n" -ForegroundColor Cyan

# Count tables
$tableCount = psql -U postgres -d praachurjo_db -t -c "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE';"
$tableCountValue = if ($tableCount) { $tableCount.Trim() } else { "0" }
Write-Host "Tables created: $tableCountValue" -ForegroundColor White

# Count enums
$enumCount = psql -U postgres -d praachurjo_db -t -c "SELECT COUNT(*) FROM pg_type WHERE typtype = 'e';"
$enumCountValue = if ($enumCount) { $enumCount.Trim() } else { "0" }
Write-Host "Custom types (enums): $enumCountValue" -ForegroundColor White

# Display connection info
Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "Connection Information" -ForegroundColor Cyan
Write-Host "================================`n" -ForegroundColor Cyan
Write-Host "Host:     localhost" -ForegroundColor White
Write-Host "Port:     5432" -ForegroundColor White
Write-Host "Database: praachurjo_db" -ForegroundColor White
Write-Host "User:     postgres" -ForegroundColor White

Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "Setup Complete!" -ForegroundColor Green
Write-Host "================================`n" -ForegroundColor Cyan

Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Update backend/.env with your database credentials" -ForegroundColor White
Write-Host "2. Run: npm install (if not done)" -ForegroundColor White
Write-Host "3. Run: npm start" -ForegroundColor White
Write-Host "`nFor queries, check: database/queries/common_queries.sql`n" -ForegroundColor White

# Clear password from environment
$env:PGPASSWORD = $null
