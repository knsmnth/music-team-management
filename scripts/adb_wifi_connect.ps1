# ADB Wi-Fi Pairing & Connection Helper (PowerShell)

Write-Host "========================================================" -ForegroundColor Cyan
Write-Host "      ADB Wi-Fi Pairing & Connection Helper" -ForegroundColor Cyan
Write-Host "========================================================" -ForegroundColor Cyan
Write-Host ""

if (-not (Get-Command adb -ErrorAction SilentlyContinue)) {
    Write-Host "[!] Error: adb command not found in PATH." -ForegroundColor Red
    exit 1
}

Write-Host "Make sure your Android device and host machine are on the SAME Wi-Fi network."
Write-Host "On your phone, enable 'Wireless debugging' under Developer Options.`n"

$needPair = Read-Host "Do you need to PAIR a new device? (y/N)"

if ($needPair -eq 'y' -or $needPair -eq 'Y') {
    $pairAddr = Read-Host "Enter Pairing IP and Port (e.g. 192.168.1.50:37123)"
    $pairCode = Read-Host "Enter 6-digit Wi-Fi Pairing Code"
    
    Write-Host "Pairing with $pairAddr..." -ForegroundColor Yellow
    adb pair $pairAddr $pairCode
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[!] Pairing failed. Please check your inputs." -ForegroundColor Red
        exit 1
    }
    Write-Host "[+] Pairing successful!`n" -ForegroundColor Green
}

$connectAddr = Read-Host "Enter Wireless Debugging IP and Port (e.g. 192.168.1.50:41235)"

Write-Host "Connecting to $connectAddr..." -ForegroundColor Yellow
adb connect $connectAddr

Write-Host "`nCurrent ADB devices attached:" -ForegroundColor Green
adb devices
Write-Host "========================================================" -ForegroundColor Cyan
