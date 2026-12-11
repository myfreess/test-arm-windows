param(
    [string]$ToolchainRoot = (Join-Path $env:USERPROFILE '.moon'),
    [int]$Count = 5
)

$ErrorActionPreference = 'Stop'
$oldRoot = $env:MOON_TOOLCHAIN_ROOT
$results = @()
try {
    $env:MOON_TOOLCHAIN_ROOT = $ToolchainRoot
    foreach ($i in 1..$Count) {
        $root = Join-Path ([IO.Path]::GetTempPath()) ('moon-exit-' + [guid]::NewGuid().ToString('N'))
        [void][IO.Directory]::CreateDirectory("$root/bin")
        Copy-Item -LiteralPath "$ToolchainRoot/bin/moon.exe" -Destination "$root/bin/moon.exe"
        & "$root/bin/moon.exe" version | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Version command failed.' }
        $timer = [Diagnostics.Stopwatch]::StartNew()
        $attempt = 0
        while ($true) {
            $attempt++
            try {
                [IO.Directory]::Move("$root/bin", "$root/published")
                $results += [pscustomobject]@{ Probe=$i; Attempt=$attempt; ElapsedMs=$timer.ElapsedMilliseconds; Result='Success' }
                break
            } catch {
                $code = $_.Exception.GetBaseException().HResult -band 0xffff
                $results += [pscustomobject]@{ Probe=$i; Attempt=$attempt; ElapsedMs=$timer.ElapsedMilliseconds; Result='Denied'; Code=$code }
                if ($code -notin @(5,32,33) -or $timer.ElapsedMilliseconds -gt 10000) { throw }
                Start-Sleep -Milliseconds 100
            }
        }
    }
} finally {
    $env:MOON_TOOLCHAIN_ROOT = $oldRoot
}
$results | ConvertTo-Json
