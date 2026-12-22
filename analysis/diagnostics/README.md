# Adobe installer diagnostics

Support scripts for a failed GenP-Auto Adobe install (for example setup exit
code 1):

- `Run-AdobeDiagnostics.cmd` starts `Collect-AdobeDiagnostics.ps1` with
  `powershell.exe -NoProfile -ExecutionPolicy Bypass`. The PowerShell script
  re-launches itself elevated (UAC) when needed.
- It collects OS and disk information, installed Adobe products, processes,
  services, recent installer logs and GenP temp logs. It writes `report.txt`,
  copied logs and a ZIP with the results.
- The default output is the Desktop. When no Desktop is available, the output
  is written next to these scripts.

Optional `Collect-AdobeDiagnostics.ps1` arguments: `-InstallerPath <dir>`,
`-OutputRoot <dir>`, `-NoPause`, `-NoElevate` (testing only).

Generated `AdobeInstall-Diagnostics-<host>-<stamp>/` folders and `.zip`
archives contain local machine logs. They are git-ignored and must not be
committed or shared publicly without reviewing their contents.
