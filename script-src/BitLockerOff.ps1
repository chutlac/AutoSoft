$ErrorActionPreference = 'SilentlyContinue'

foreach ($d in 'C', 'D', 'E', 'F') {
    if (Get-PSDrive -Name $d -ErrorAction SilentlyContinue) {
        manage-bde -off ($d + ':') | Out-Null
    }
}
exit 0
