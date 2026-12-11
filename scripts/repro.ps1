# Run manually inside the runner, after attaching the desired tracing tools.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[void][IO.Directory]::CreateDirectory('./diagnostics')
$installer = Join-Path $PWD 'diagnostics/installer.ps1'
Invoke-WebRequest 'https://cli.moonbitlang.com/install/powershell.ps1' -OutFile $installer
Get-FileHash -LiteralPath $installer | Format-List | Out-File ./diagnostics/installer-sha256.txt
$env:MOONBIT_INSTALL_VERSION = 'nightly'
Start-Transcript -Path ./diagnostics/install-transcript.txt
try {
    & $installer
} catch {
    $_ | Format-List * -Force | Out-File ./diagnostics/install-error.txt
    $_.Exception.GetBaseException() | Format-List * -Force | Add-Content ./diagnostics/install-error.txt
    throw
} finally {
    Stop-Transcript
}
