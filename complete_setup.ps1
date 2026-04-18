# Smart Focus Cube - Complete Setup Script
# Run this in PowerShell: .\complete_setup.ps1

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "  SMART FOCUS CUBE - Complete Setup" -ForegroundColor Cyan  
Write-Host "========================================`n" -ForegroundColor Cyan

$projectRoot = $PSScriptRoot

# Create ESP32 folders
Write-Host "[1/2] Creating ESP32 project structure..." -ForegroundColor Yellow
New-Item -ItemType Directory -Force -Path "$projectRoot\include" | Out-Null
New-Item -ItemType Directory -Force -Path "$projectRoot\src" | Out-Null
New-Item -ItemType Directory -Force -Path "$projectRoot\lib" | Out-Null  
New-Item -ItemType Directory -Force -Path "$projectRoot\test" | Out-Null
Write-Host "✓ ESP32 folders created`n" -ForegroundColor Green

# Create Flutter folders  
Write-Host "[2/2] Creating Flutter project structure..." -ForegroundColor Yellow
Write-Host "Run this command:" -ForegroundColor White
Write-Host "  flutter create --org com.kings.cse --project-name focus_cube_app mobile_app`n" -ForegroundColor Cyan

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Folders created successfully!" -ForegroundColor Green
Write-Host "========================================`n" -ForegroundColor Cyan

Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. I'll create all the ESP32 code files now"
Write-Host "2. Run: flutter create --org com.kings.cse --project-name focus_cube_app mobile_app"  
Write-Host "3. I'll copy all Flutter files automatically`n"

Read-Host "Press Enter to continue"
