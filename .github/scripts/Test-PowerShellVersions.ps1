#!/usr/bin/env pwsh
<#
.SYNOPSIS
	Runs the test suite of the packaged module on every supported PowerShell version.

.DESCRIPTION
	Tests the first release (x.y.0) of each PowerShell version, from the minimum declared in the module
	manifest to the newest stable one. Requires the GitHub CLI and a module packaged in `out/publish`.
#>

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$root = Resolve-Path "$PSScriptRoot/../.."
$minimum = [version](Import-PowerShellDataFile "$root/PoSh.FluidTemplateEngine.psd1").PowerShellVersion

$tags = gh api --paginate 'repos/PowerShell/PowerShell/releases?per_page=100' `
	--jq '.[] | select(.prerelease or .draft | not) | .tag_name'
if ($LASTEXITCODE -ne 0) { throw 'Could not list PowerShell releases' }
$versions = $tags -match '^v\d+\.\d+\.0$' | ForEach-Object { [version]$_.Substring(1) } |
	Where-Object { $_ -ge $minimum } | Sort-Object -Unique
if (-not $versions) { throw "No PowerShell release found from version $minimum" }
Write-Host "PowerShell versions to test: $($versions -join ', ')"

$platform = $IsWindows ? 'win' : $IsMacOS ? 'osx' : 'linux'
$arch = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLower()
$extension = $IsWindows ? 'zip' : 'tar.gz'
$workDir = Join-Path ([IO.Path]::GetTempPath()) "pwsh-$([guid]::NewGuid())"

# Child processes would otherwise load the built-in modules of the current PowerShell version
$env:PSModulePath = $null

# A failure on one version does not prevent testing the next ones
$failed = foreach ($version in $versions) {
	Write-Host "::group::PowerShell $version"
	$failure = $null
	try {
		$target = New-Item -ItemType Directory -Path "$workDir/$version"
		$file = "powershell-$version-$platform-$arch.$extension"
		$url = "https://github.com/PowerShell/PowerShell/releases/download/v$version/$file"
		Invoke-WebRequest -Uri $url -OutFile "$workDir/$file" -MaximumRetryCount 3 -RetryIntervalSec 5

		if ($IsWindows) {
			Expand-Archive -Path "$workDir/$file" -DestinationPath $target
		} else {
			tar -xzf "$workDir/$file" -C $target
			chmod +x "$target/pwsh"
		}

		# Paths of the Pester configuration are relative to the repository root
		& "$target/pwsh" -NoProfile -NonInteractive -WorkingDirectory $root -File "$root/run.ps1" -Mode Tests | Out-Host
		if ($LASTEXITCODE -ne 0) { $failure = "tests exited with code $LASTEXITCODE" }
	} catch {
		$failure = "$_"
	}
	Write-Host '::endgroup::'

	if ($failure) {
		Write-Host "::error::PowerShell ${version}: $failure"
		$version
	} else {
		Write-Host "✅ PowerShell $version"
	}
}

Remove-Item $workDir -Recurse -Force -ErrorAction Ignore
if ($failed) { throw "Failed on PowerShell $($failed -join ', ')" }
