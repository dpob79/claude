param(
    [string]$ConfigFile = "apps-config.json",
    [string]$AppName = $null
)

# Load configuration file
if (-not (Test-Path $ConfigFile)) {
    Write-Host "Error: Configuration file '$ConfigFile' not found!" -ForegroundColor Red
    exit 1
}

$config = Get-Content $ConfigFile | ConvertFrom-Json

# Filter applications if specific app requested
$appsToInstall = if ($AppName) {
    $config.applications | Where-Object { $_.Name -eq $AppName }
    if (-not $appsToInstall) {
        Write-Host "Error: Application '$AppName' not found in configuration!" -ForegroundColor Red
        exit 1
    }
    $appsToInstall
} else {
    $config.applications
}

# Install each application
foreach ($appConfig in $appsToInstall) {
    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "Processing: $($appConfig.Name)" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    
    try {
        # Get the latest version from download page
        Write-Host "Fetching download page..." -ForegroundColor Yellow
        $webPage = Invoke-WebRequest -Uri $appConfig.DownloadPageUrl -UseBasicParsing
        $downloadLink = ($webPage.Links | Where-Object { $_.href -match $appConfig.LinkPattern } | Select-Object -First 1).href

        if (-not $downloadLink) {
            Write-Host "Error: Could not find download link matching pattern '$($appConfig.LinkPattern)'" -ForegroundColor Red
            continue
        }

        # Build full URL
        $url = if ($appConfig.LinkPrefix) {
            $appConfig.LinkPrefix + $downloadLink
        } else {
            $downloadLink
        }

        $installer = "$env:TEMP\$($appConfig.Name)-installer.exe"

        # Download installer
        Write-Host "Downloading from: $url" -ForegroundColor Green
        Invoke-WebRequest -Uri $url -OutFile $installer

        # Install application
        Write-Host "Installing $($appConfig.Name)..." -ForegroundColor Green
        Start-Process -FilePath $installer -ArgumentList $appConfig.InstallArgs -Wait

        # Clean up
        Remove-Item $installer -Force
        Write-Host "$($appConfig.Name) installation complete!" -ForegroundColor Green
    }
    catch {
        Write-Host "Error installing $($appConfig.Name): $_" -ForegroundColor Red
    }
}

Write-Host "`nAll installations complete!" -ForegroundColor Cyan
