[CmdletBinding()]
param(
    [ValidateSet('Debug', 'Release')]
    [string] $Config = 'Release',

    [ValidateSet('Win32', 'Win64')]
    [string] $Platform = 'Win32',

    [string] $OutPath = '',

    [string] $BaselinePath = '',

    [switch] $UpdateBaseline
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
# Handle native exit codes explicitly even when the caller enables PowerShell's native error preference.
$PSNativeCommandUseErrorActionPreference = $false

$lRepoRoot = Split-Path -Parent $PSScriptRoot
$lDakExe = $env:DAK_EXE

if ([string]::IsNullOrWhiteSpace($lDakExe)) {
    throw 'DAK_EXE is not set. Point it to DelphiAIKit.exe before running static analysis.'
}

if (-not (Test-Path -LiteralPath $lDakExe -PathType Leaf)) {
    throw "DAK_EXE does not point to an existing file: $lDakExe"
}

$lProject = Join-Path $lRepoRoot 'tests\MaxLogicAccessibilityFramework.Tests.dproj'
if (-not (Test-Path -LiteralPath $lProject -PathType Leaf)) {
    throw "Project file not found: $lProject"
}

if ([string]::IsNullOrWhiteSpace($OutPath)) {
    $lTimestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $OutPath = Join-Path $env:TEMP "dak\Accessibility-Framework\static-analysis-$lTimestamp-$PID"
}

if ([string]::IsNullOrWhiteSpace($BaselinePath)) {
    $BaselinePath = Join-Path $PSScriptRoot 'static-analysis-baseline.json'
}

$lOutPath = [System.IO.Path]::GetFullPath($OutPath)
$lBaselinePath = [System.IO.Path]::GetFullPath($BaselinePath)
$lBaselineParent = Split-Path -Parent $lBaselinePath
if (-not (Test-Path -LiteralPath $lBaselineParent -PathType Container)) {
    throw "Static-analysis baseline directory not found: $lBaselineParent"
}

if ((-not $UpdateBaseline) -and
    (-not (Test-Path -LiteralPath $lBaselinePath -PathType Leaf))) {
    throw "Static-analysis baseline not found: $lBaselinePath. Use -UpdateBaseline to establish it intentionally."
}

$lDUnitXPathMasks = '*\Embarcadero\Studio\23.0\source\DUnitX\*;*\3rdParty\VSoft\DUnitX\Source\*'
$lIgnoredFixInsightCodes = 'C101;C102;C103;O801;O803;O804;W528'
$lArguments = @(
    'analyze'
    '--project', $lProject
    '--delphi', '23.0'
    '--platform', $Platform
    '--config', $Config
    '--workspace-root', $lRepoRoot
    '--out', $lOutPath
    '--fi-formats', 'txt'
    '--fixinsight', 'true'
    '--pascal-analyzer', 'true'
    '--exclude-path-masks', $lDUnitXPathMasks
    '--ignore-warning-ids', $lIgnoredFixInsightCodes
)

$lPreviousEnvironment = @{
    DAK_BASELINE = [Environment]::GetEnvironmentVariable('DAK_BASELINE', 'Process')
    DAK_GATE = [Environment]::GetEnvironmentVariable('DAK_GATE', 'Process')
    DAK_CI = [Environment]::GetEnvironmentVariable('DAK_CI', 'Process')
    DAK_UPDATE_BASELINE = [Environment]::GetEnvironmentVariable('DAK_UPDATE_BASELINE', 'Process')
}

Write-Output "Analyzing $lProject [$Platform|$Config]"
try {
    $env:DAK_BASELINE = $lBaselinePath
    $env:DAK_GATE = if ($UpdateBaseline) { '0' } else { '1' }
    # DAK_CI can enable the gate independently of DAK_GATE.
    $env:DAK_CI = '0'
    $env:DAK_UPDATE_BASELINE = if ($UpdateBaseline) { '1' } else { '0' }

    & $lDakExe @lArguments
    $lExitCode = $LASTEXITCODE
} finally {
    foreach ($lName in $lPreviousEnvironment.Keys) {
        $lValue = $lPreviousEnvironment[$lName]
        if ($null -eq $lValue) {
            Remove-Item -LiteralPath "Env:$lName" -ErrorAction SilentlyContinue
        } else {
            Set-Item -LiteralPath "Env:$lName" -Value $lValue
        }
    }

}

$lSummaryPath = Join-Path $lOutPath 'summary.json'
if ($lExitCode -ne 0) {
    $lMessage = "DAK static analysis failed with exit code $lExitCode. Reports: $lOutPath"
    if ($lExitCode -eq 3 -and (Test-Path -LiteralPath $lSummaryPath -PathType Leaf)) {
        $lDeltaPath = Join-Path $lOutPath 'delta.json'
        try {
            # Early failures can leave an earlier delta. Read reasons only with a current policy failure.
            $lSummary = Get-Content -LiteralPath $lSummaryPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($lSummary.status.policy -eq 'fail' -and (Test-Path -LiteralPath $lDeltaPath -PathType Leaf)) {
                $lDelta = Get-Content -LiteralPath $lDeltaPath -Raw -Encoding UTF8 | ConvertFrom-Json
                $lMessage += " Gate reasons: $($lDelta.gate.reasons -join '; ')"
            }
        } catch {
            Write-Warning "Could not read DAK gate diagnostics: $($_.Exception.Message)"
        }
    }
    throw $lMessage
}

if (-not (Test-Path -LiteralPath $lSummaryPath -PathType Leaf)) {
    throw "Static analysis summary not found: $lSummaryPath"
}

$lSummary = Get-Content -LiteralPath $lSummaryPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($lSummary.schema_version -ne 3) {
    throw "Unsupported DAK static-analysis schema: $($lSummary.schema_version)"
}

if (($lSummary.status.finalization -ne 'complete') -or
    ($lSummary.status.ownership_resolution -ne 'complete') -or
    ($lSummary.status.postprocessor -ne 'complete') -or
    ($lSummary.analyzers.fixinsight.status -ne 'complete') -or
    ($lSummary.analyzers.pascal_analyzer.status -ne 'complete')) {
    throw 'DAK static-analysis infrastructure, ownership resolution, or an analyzer did not complete.'
}

$lExpectedPolicy = if ($UpdateBaseline) { 'not_evaluated' } else { 'pass' }
if ($lSummary.status.policy -ne $lExpectedPolicy) {
    throw "DAK static-analysis policy did not pass: $($lSummary.status.policy)"
}

$lUnknown = $lSummary.counts.unknown.total
if ($lUnknown -ne 0) {
    throw "DAK retained $lUnknown findings with unknown ownership."
}

if (-not $UpdateBaseline) {
    & $lDakExe analyze-report --out $lOutPath --verify
    $lVerifyExitCode = $LASTEXITCODE
    if ($lVerifyExitCode -ne 0) {
        throw "DAK static-analysis artifact verification failed with exit code $lVerifyExitCode. Reports: $lOutPath"
    }
}

$lFixInsightOwned = $lSummary.counts.actionable.fixinsight.ownership.project +
    $lSummary.counts.actionable.fixinsight.ownership.repository
$lPalOwned = $lSummary.counts.actionable.pascal_analyzer.ownership.project +
    $lSummary.counts.actionable.pascal_analyzer.ownership.repository
$lPalExternal = $lSummary.counts.external.pascal_analyzer.total
$lPalStrong = $lSummary.counts.actionable.pascal_analyzer.strong_warnings
$lIgnored = $lSummary.counts.ignored.total
$lAdvisory = $lSummary.counts.advisory_metrics.total
$lDakHash = $lSummary.compatibility.context.dak.executable_sha256
$lDakHead = $lSummary.compatibility.context.dak.head

Write-Output "ANALYSIS_SCHEMA version=$($lSummary.schema_version)"
Write-Output "ANALYSIS_COUNTS actionable_total=$($lSummary.counts.actionable.total) fixinsight_owned=$lFixInsightOwned pal_owned=$lPalOwned pal_strong=$lPalStrong"
Write-Output "ANALYSIS_PROJECTIONS ignored=$lIgnored external_pal=$lPalExternal advisory_metrics=$lAdvisory unknown=$lUnknown"
Write-Output "ANALYSIS_GATE status=$($lSummary.status.policy) baseline=$lBaselinePath updated=$($UpdateBaseline.IsPresent)"
Write-Output "ANALYSIS_TOOL dak_sha256=$lDakHash dak_head=$lDakHead"
Write-Output "ANALYSIS_POLICY fixinsight_ignored_codes=$lIgnoredFixInsightCodes"
Write-Output "ANALYSIS_ARTIFACTS $lOutPath"
Write-Output 'ANALYSIS_OK'
