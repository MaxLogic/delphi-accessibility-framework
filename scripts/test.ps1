[CmdletBinding()]
param(
    [ValidateSet('Debug', 'Release')]
    [string] $Config = 'Debug',

    [ValidateSet('Win32', 'Win64')]
    [string] $Platform = 'Win32',

    [string] $Filter = '',

    [string] $LogPath = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$lRepoRoot = Split-Path -Parent $PSScriptRoot

& (Join-Path $PSScriptRoot 'build.ps1') -Config $Config -Platform $Platform

$lTestExe = Join-Path $lRepoRoot "bin\$Platform\$Config\MaxLogicAccessibilityFramework.Tests.exe"
if (-not (Test-Path -LiteralPath $lTestExe -PathType Leaf)) {
    throw "Test executable not found: $lTestExe"
}

$lArguments = @()
if ([string]::IsNullOrWhiteSpace($Filter)) {
    $lCompatibilityExe = Join-Path $lRepoRoot "bin\$Platform\$Config\MaxLogicAccessibilityFramework.NoTmsAdapter.Tests.exe"
    if (-not (Test-Path -LiteralPath $lCompatibilityExe -PathType Leaf)) {
        throw "Test executable not found: $lCompatibilityExe"
    }

    Write-Output "Running $lCompatibilityExe"
    $lCompatibilityOutput = @()
    & $lCompatibilityExe 2>&1 | Tee-Object -Variable lCompatibilityOutput
    $lCompatibilityExit = $LASTEXITCODE
    if ($lCompatibilityExit -ne 0) {
        throw "NoTmsAdapter tests failed with exit code $lCompatibilityExit"
    }

    $lCompatibilitySummary = $lCompatibilityOutput | Select-String -Pattern '^NO_TMS_ADAPTER_RESULT tests=(\d+) passed=(\d+)$'
    if (-not $lCompatibilitySummary -or [int] $lCompatibilitySummary.Matches[0].Groups[1].Value -le 0 -or
        $lCompatibilitySummary.Matches[0].Groups[1].Value -ne $lCompatibilitySummary.Matches[0].Groups[2].Value) {
        throw 'NoTmsAdapter tests did not report a passing, nonempty test run.'
    }
} else {
    $lArguments += "--include:$Filter"
}

Write-Output "Running $lTestExe"
$lOutput = @()
if (-not [string]::IsNullOrWhiteSpace($LogPath)) {
    $lResolvedLogPath = [System.IO.Path]::GetFullPath($LogPath)
    $lLogParent = Split-Path -Parent $lResolvedLogPath
    if (-not (Test-Path -LiteralPath $lLogParent -PathType Container)) {
        throw "Test log directory not found: $lLogParent"
    }

    & $lTestExe @lArguments 2>&1 |
        Tee-Object -Variable lOutput |
        Tee-Object -FilePath $lResolvedLogPath
} else {
    & $lTestExe @lArguments 2>&1 | Tee-Object -Variable lOutput
}

$lExitCode = $LASTEXITCODE

if ($lExitCode -ne 0) {
    throw "Test executable failed with exit code $lExitCode"
}

$lSummary = $lOutput | Select-String -Pattern '^DUNITX_RESULT tests=(\d+) passed=(\d+) failures=0 errors=0 ignored=0$'
if (-not $lSummary) {
    throw 'DUnitX summary did not report zero failures, zero errors, and zero ignored tests.'
}

$lMatch = [regex]::Match($lSummary.Line, '^DUNITX_RESULT tests=(\d+)')
if (-not $lMatch.Success -or [int] $lMatch.Groups[1].Value -le 0) {
    throw 'DUnitX did not report any discovered tests.'
}

Write-Output 'TEST_OK'
