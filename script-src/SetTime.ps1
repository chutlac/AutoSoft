$ErrorActionPreference = 'SilentlyContinue'

Stop-Service -Name w32time -Force
w32tm /unregister
w32tm /register
w32tm /config /syncfromflags:manual /manualpeerlist:'0.vn.pool.ntp.org,0x09' /update
Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\W32Time\Parameters' -Name 'Type' -Value 'NTP'
Start-Service -Name w32time
Start-Sleep -Seconds 5
w32tm /resync /force
if ($null -eq $LASTEXITCODE) { exit 1 }
exit $LASTEXITCODE
