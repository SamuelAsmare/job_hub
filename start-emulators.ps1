$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
$apiProcess = $null
try {
    $existingListener = Get-NetTCPConnection -State Listen -LocalPort 5001 -ErrorAction SilentlyContinue
    if ($existingListener) {
        throw 'Port 5001 is already in use. Stop the previous JobHub emulator session with Ctrl+C and wait for export to finish.'
    }

    # Run the same Express API directly for local development. This avoids
    # Windows Functions worker startup timeouts while keeping Auth/Firestore local.
    $apiEnvironment = @{
        FIREBASE_AUTH_EMULATOR_HOST = '127.0.0.1:9099'
        FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080'
        FIREBASE_STORAGE_EMULATOR_HOST = '127.0.0.1:9199'
        GCLOUD_PROJECT = 'jobhub-smny'
        FIREBASE_PROJECT_ID = 'jobhub-smny'
        JOBHUB_LOCAL_API_PORT = '5001'
    }
    $previousEnvironment = @{}
    try {
        foreach ($name in $apiEnvironment.Keys) {
            $previousEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
            [Environment]::SetEnvironmentVariable($name, $apiEnvironment[$name], 'Process')
        }
        $logPrefix = Join-Path $env:TEMP "jobhub-local-api-$PID"
        $apiProcess = Start-Process -FilePath (Get-Command node -ErrorAction Stop).Source `
            -ArgumentList ('"' + (Join-Path $PSScriptRoot 'functions/local-server.js') + '"') `
            -WindowStyle Hidden -PassThru `
            -RedirectStandardOutput "$logPrefix.out.log" -RedirectStandardError "$logPrefix.err.log"
    } finally {
        foreach ($name in $previousEnvironment.Keys) {
            [Environment]::SetEnvironmentVariable($name, $previousEnvironment[$name], 'Process')
        }
    }

    $apiReady = $false
    for ($attempt = 0; $attempt -lt 60; $attempt++) {
        if ($apiProcess.HasExited) { break }
        try {
            $health = Invoke-RestMethod 'http://127.0.0.1:5001/jobhub-smny/us-central1/api/health' -TimeoutSec 2
            if ($health.success) { $apiReady = $true; break }
        } catch { }
        Start-Sleep -Seconds 1
    }
    if (-not $apiReady) {
        throw "Local API did not start. See $logPrefix.err.log"
    }
    Write-Host 'JobHub local API ready on port 5001.'

    $arguments = @(
        'firebase-tools'
        'emulators:start'
        '--project'
        'jobhub-smny'
        '--only'
        'auth,firestore,storage'
        '--export-on-exit=./emulator-data'
    )
    if (Test-Path './emulator-data/firebase-export-metadata.json') {
        $arguments += '--import=./emulator-data'
        Write-Host 'Restoring saved accounts and data.'
    } elseif (Test-Path '../job_hub/emulator-data/firebase-export-metadata.json') {
        $arguments += '--import=../job_hub/emulator-data'
        Write-Host 'Restoring accounts and data from the original workspace.'
    } else {
        Write-Host 'No saved export found. Starting with empty emulators.'
    }
    & npx @arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Firebase Emulator exited with code $LASTEXITCODE."
    }
} finally {
    if ($null -ne $apiProcess -and -not $apiProcess.HasExited) {
        Stop-Process -Id $apiProcess.Id -ErrorAction SilentlyContinue
    }
    Pop-Location
}
