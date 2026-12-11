# Windows ARM debug

Minimal GitHub-hosted `windows-11-arm` runner for investigating the MoonBit Windows installer.

After installing an SDK, `scripts/minimal-lock.ps1 -ToolchainRoot PATH_TO_SDK` probes whether a copied `moon.exe` can have its parent directory moved immediately after exiting.

Run **Actions → Windows ARM debug → Run workflow**. Changes to the workflow or SSH setup also start a run. The job publishes an `ssh-connection` artifact before waiting, and prints its SSH configuration in the job summary.

Only the SSH key listed in `debug/authorized_keys` can connect. Its private key is kept on the operator's computer, outside this repository. The relay's public host key is pinned in `debug/known_hosts`. The relay is the public upterm service; remote commands and file transfers require the authorized key. Repository credentials are not persisted by checkout.

Use `ssh -i PATH_TO_PRIVATE_KEY -o UserKnownHostsFile=debug/known_hosts -o StrictHostKeyChecking=yes USER@uptermd.upterm.dev`, taking `USER` from the connection artifact. The remote terminal is MSYS2 bash. Windows PowerShell 7 is available at `/c/Program Files/PowerShell/7/pwsh.exe`.

To reproduce the installer failure, run `pwsh -NoProfile -File scripts/repro.ps1` from the repository workspace. It saves the installer, SHA-256, transcript and exception details under `diagnostics/`. Installation is manual so tracing can be started first.

Create `continue` in the workspace (`touch continue` from bash, or `New-Item continue` from PowerShell) to finish. Otherwise the wait ends after 45 minutes; the job has a 60-minute hard limit, and an unused SSH session closes after 15 minutes. The final `diagnostics` artifact preserves the output for seven days. No schedules or pull request triggers are configured.
