# PostgreSQL Setup Guide for Windows

PostgreSQL is not installed on your system. Here are your options:

## Option 1: Install PostgreSQL Locally (Recommended for Development)

### Step 1: Download PostgreSQL
1. Visit: https://www.postgresql.org/download/windows/
2. Download the installer (PostgreSQL 16 recommended)
3. Run the installer

### Step 2: Installation Settings
- **Installation Directory**: Default (`C:\Program Files\PostgreSQL\16\`)
- **Data Directory**: Default
- **Password**: Set a strong password (you'll use this for 'postgres' user)
- **Port**: 5432 (default)
- **Locale**: Default
- **Components**: Install all (PostgreSQL Server, pgAdmin 4, Command Line Tools)

### Step 3: Add to PATH (Important!)
After installation, add PostgreSQL bin directory to PATH:

**Method 1: Using PowerShell (Run as Administrator)**
```powershell
# Replace '16' with your PostgreSQL version
$pgPath = "C:\Program Files\PostgreSQL\16\bin"
[Environment]::SetEnvironmentVariable("Path", $env:Path + ";$pgPath", [EnvironmentVariableTarget]::Machine)
```

**Method 2: Using GUI**
1. Search "Environment Variables" in Windows
2. Click "Environment Variables"
3. Under "System variables", find "Path"
4. Click "Edit" → "New"
5. Add: `C:\Program Files\PostgreSQL\16\bin`
6. Click OK
7. **Restart PowerShell/Terminal**

### Step 4: Verify Installation
```powershell
# Close and reopen PowerShell, then run:
psql --version
```

### Step 5: Create Database
```powershell
# Connect to PostgreSQL (will prompt for password)
psql -U postgres

# In psql shell, create database:
CREATE DATABASE praachurjo_db;

# Exit psql
\q
```

### Step 6: Load Schema
```powershell
# From project root
psql -U postgres -d praachurjo_db -f backend/database/schema.sql

# Optional: Load seed data
psql -U postgres -d praachurjo_db -f backend/database/seed.sql
```

---

## Option 2: Use Docker (Easy & Portable)

### Prerequisites
- Install Docker Desktop: https://www.docker.com/products/docker-desktop/

### Create Docker Setup Files

**docker-compose.yml** (already created for you in backend folder)

### Start PostgreSQL
```powershell
# Navigate to backend folder
cd backend

# Start PostgreSQL container
docker-compose up -d

# Check if running
docker ps
```

### Access Database
```powershell
# Using Docker exec
docker exec -it praachurjo-postgres psql -U postgres -d praachurjo_db

# Or install pgAdmin or DBeaver to connect via GUI
# Host: localhost
# Port: 5432
# Username: postgres
# Password: postgres123
# Database: praachurjo_db
```

### Load Schema with Docker
```powershell
# From project root
docker exec -i praachurjo-postgres psql -U postgres -d praachurjo_db < backend/database/schema.sql

# Load seed data
docker exec -i praachurjo-postgres psql -U postgres -d praachurjo_db < backend/database/seed.sql
```

### Stop PostgreSQL
```powershell
cd backend
docker-compose down
```

---

## Option 3: Use Cloud Database (Production-Ready)

### Free Tier Options:

1. **Supabase** (Recommended)
   - Visit: https://supabase.com
   - Create account & new project
   - Get connection string
   - Use SQL Editor to paste schema.sql

2. **ElephantSQL**
   - Visit: https://www.elephantsql.com
   - Free tier: 20MB
   - Get connection URL

3. **Railway**
   - Visit: https://railway.app
   - Free tier with PostgreSQL
   - Get connection string

### Using Cloud Database
Update your `.env` file:
```env
DB_HOST=your-cloud-host.com
DB_PORT=5432
DB_NAME=praachurjo_db
DB_USER=your-username
DB_PASSWORD=your-password
DB_SSL=true
```

---

## Option 4: GUI Database Clients (Easier for Beginners)

Install one of these tools to manage PostgreSQL visually:

1. **pgAdmin** (Official)
   - Comes with PostgreSQL installer
   - Or download: https://www.pgadmin.org/download/

2. **DBeaver** (Multi-database)
   - Download: https://dbeaver.io/download/
   - Free, open-source
   - Supports many databases

3. **TablePlus** (Modern UI)
   - Download: https://tableplus.com/
   - Free tier available

### Using GUI Tools:
1. Create new connection
2. Enter credentials
3. Create database `praachurjo_db`
4. Open SQL editor
5. Copy/paste schema.sql
6. Execute

---

## Quick Start Script (After PostgreSQL is Installed)

Save this as `setup-db.ps1` in backend folder:

```powershell
# Check if psql is available
if (-not (Get-Command psql -ErrorAction SilentlyContinue)) {
    Write-Host "Error: PostgreSQL is not installed or not in PATH" -ForegroundColor Red
    exit 1
}

Write-Host "Creating database..." -ForegroundColor Green
psql -U postgres -c "CREATE DATABASE praachurjo_db;" 2>$null

Write-Host "Loading schema..." -ForegroundColor Green
psql -U postgres -d praachurjo_db -f database/schema.sql

Write-Host "Loading seed data..." -ForegroundColor Green
psql -U postgres -d praachurjo_db -f database/seed.sql

Write-Host "Database setup complete!" -ForegroundColor Green
```

Run with:
```powershell
cd backend
.\setup-db.ps1
```

---

## Troubleshooting

### "psql not recognized" after installation
- Restart PowerShell/Terminal
- Check PATH was added correctly
- Use full path: `"C:\Program Files\PostgreSQL\16\bin\psql.exe"`

### "password authentication failed"
- Use the password you set during installation
- Default user is `postgres`

### Port 5432 already in use
- Another PostgreSQL instance is running
- Change port in postgresql.conf
- Or stop other instance

### Connection refused
- Check PostgreSQL service is running
- Run: `services.msc` → Find PostgreSQL service → Start it

---

## Recommended Path for Your Project

**For Development:**
1. ✅ Install PostgreSQL locally (Option 1)
2. ✅ Use Docker (Option 2) - if you're familiar with Docker

**For Production:**
1. ✅ Use cloud database (Option 3)
2. ✅ Consider managed services (AWS RDS, Azure PostgreSQL)

---

## Next Steps After Setup

1. Update `backend/.env` with your credentials
2. Test connection with Node.js
3. Run the application
4. Use pgAdmin or DBeaver to browse data

Need help? Check the main README at `backend/database/README.md`
