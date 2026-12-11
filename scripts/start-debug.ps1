$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$toolDir = Join-Path $env:RUNNER_TEMP 'upterm'
[void][IO.Directory]::CreateDirectory($toolDir)
[void][IO.Directory]::CreateDirectory((Join-Path $env:GITHUB_WORKSPACE 'diagnostics'))
$archive = Join-Path $toolDir 'upterm.tar.gz'
Invoke-WebRequest 'https://github.com/owenthereal/upterm/releases/download/v0.41.1/upterm_windows_arm64.tar.gz' -OutFile $archive
if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne 'a9991e47dc90309e7d76894a9f1ee35f2f727fbafdc603b4ee7042b6dbb55a24') {
    throw 'Upterm archive checksum mismatch.'
}
tar -xzf $archive -C $toolDir

# Use a native ARM64 transport, with the same MSYS2 login shell as action-upterm.
if (-not (Test-Path -LiteralPath 'C:/msys64/usr/bin/bash.exe')) {
    throw 'The runner image does not contain the expected MSYS2 bash.'
}
$env:PATH = "$toolDir;C:\msys64\usr\bin;$env:PATH"
$env:MSYS2_PATH_TYPE = 'inherit'
foreach ($entry in @{
    XDG_RUNTIME_DIR = (Join-Path $toolDir 'run')
    XDG_STATE_HOME = (Join-Path $toolDir 'state')
    XDG_CONFIG_HOME = (Join-Path $toolDir 'config')
}.GetEnumerator()) {
    [void][IO.Directory]::CreateDirectory($entry.Value)
    [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
    "$($entry.Key)=$($entry.Value)" | Add-Content -LiteralPath $env:GITHUB_ENV
}

$upterm = Join-Path $toolDir 'upterm.exe'
$session = & $upterm host --detach --accept --output json --name arm-debug `
    --server ssh://uptermd.upterm.dev:22 `
    --known-hosts "$env:GITHUB_WORKSPACE/debug/known_hosts" `
    --authorized-keys "$env:GITHUB_WORKSPACE/debug/authorized_keys" `
    --join-timeout 15m --allow-exec --no-forwarding -- bash -l
$session | Set-Content -LiteralPath ./diagnostics/session.json -Encoding utf8
$session
$config = & $upterm session ssh-config arm-debug
$config | Set-Content -LiteralPath ./diagnostics/ssh_config -Encoding utf8
@('## Windows ARM SSH session', '```sshconfig') + $config + @('```', '', 'Create `continue` in the repository workspace to finish.') |
    Add-Content -LiteralPath $env:GITHUB_STEP_SUMMARY
