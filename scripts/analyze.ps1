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

function Invoke-DakAnalysis($Arguments, [ref]$ExitCode) {
    $lPreviousEnvironment = @{
        DAK_BASELINE = [Environment]::GetEnvironmentVariable('DAK_BASELINE', 'Process')
        DAK_GATE = [Environment]::GetEnvironmentVariable('DAK_GATE', 'Process')
        DAK_CI = [Environment]::GetEnvironmentVariable('DAK_CI', 'Process')
        DAK_UPDATE_BASELINE = [Environment]::GetEnvironmentVariable('DAK_UPDATE_BASELINE', 'Process')
    }
    try {
        $env:DAK_BASELINE = $lBaselinePath
        $env:DAK_GATE = if ($UpdateBaseline) { '0' } else { '1' }
        # DAK_CI can enable the gate independently of DAK_GATE.
        $env:DAK_CI = '0'
        $env:DAK_UPDATE_BASELINE = '0'
        & $lDakExe @Arguments
        $ExitCode.Value = $LASTEXITCODE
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
}

function Confirm-DakAnalysisReport {
    & $lDakExe analyze-report --out $lOutPath --verify
    $lVerifyExitCode = $LASTEXITCODE
    if ($lVerifyExitCode -ne 0) {
        throw "DAK static-analysis artifact verification failed with exit code $lVerifyExitCode. Reports: $lOutPath"
    }
}

# DAK writes canonical JSON objects. Compare each top-level field and the individual DAK fields.
function Get-AnalysisContextChange($Before, $After, $Prefix = '') {
    $lNames = @($Before.PSObject.Properties.Name) + @($After.PSObject.Properties.Name) | Sort-Object -Unique
    foreach ($lName in $lNames) {
        $lOld = $Before.PSObject.Properties[$lName]
        $lNew = $After.PSObject.Properties[$lName]
        if ($null -eq $lOld -or $null -eq $lNew) {
            "$Prefix$lName"
        } elseif ($lName -ceq 'dak' -and $lOld.Value -is [pscustomobject] -and $lNew.Value -is [pscustomobject]) {
            Get-AnalysisContextChange $lOld.Value $lNew.Value "$Prefix$lName."
        } elseif ((ConvertTo-Json -InputObject $lOld.Value -Depth 30 -Compress) -cne
                  (ConvertTo-Json -InputObject $lNew.Value -Depth 30 -Compress)) {
            "$Prefix$lName"
        }
    }
}

function Get-AnalysisExecutableHash($Context) {
    $lDak = $Context.PSObject.Properties['dak']
    if ($null -ne $lDak -and $null -ne $lDak.Value) {
        $lHash = $lDak.Value.PSObject.Properties['executable_sha256']
        if ($null -ne $lHash) { [string]$lHash.Value }
    }
}

function Get-AnalysisDriftRejection($Before, $After, $ChangedFields, $Reasons) {
    $lPreviousHash = Get-AnalysisExecutableHash $Before.context
    $lCurrentHash = Get-AnalysisExecutableHash $After.context
    if ([string]::IsNullOrWhiteSpace($lPreviousHash) -or [string]::IsNullOrWhiteSpace($lCurrentHash)) {
        return 'missing DAK executable hash in the baseline or current context'
    }
    if ($lPreviousHash -cnotmatch '^[0-9a-f]{64}$' -or $lCurrentHash -cnotmatch '^[0-9a-f]{64}$') {
        return 'invalid DAK executable hash in the baseline or current context'
    }
    $lNonBenignFields = @($ChangedFields | Where-Object { $_ -cnotin 'dak.head', 'project_manifest_sha256' })
    if ($lNonBenignFields.Count -gt 0) {
        return "non-benign compatibility fields: $($lNonBenignFields -join ',')"
    }
    if ((Get-AnalysisCompatibilityFingerprint $Before.context) -cne $Before.sha256) {
        return 'baseline compatibility fingerprint does not match its context'
    }
    if ((Get-AnalysisCompatibilityFingerprint $After.context) -cne $After.sha256) {
        return 'current compatibility fingerprint does not match its context'
    }
    if ($ChangedFields.Count -eq 0) {
        return 'no changed compatibility fields explain the native mismatch'
    }
    $lMismatchReason = "Baseline compatibility mismatch: $($Before.sha256) -> $($After.sha256)"
    if ($Reasons.Count -ne 1 -or $Reasons[0] -cne $lMismatchReason) {
        return "native DAK reasons: $($Reasons -join '; ')"
    }
}

function Read-AnalysisComparisonBaseline {
    $lReceiptPath = Join-Path $lOutPath 'baseline.comparison.json'
    $lReceiptHash = (Get-FileHash -LiteralPath $lReceiptPath).Hash
    if ((Get-FileHash -LiteralPath $lBaselinePath).Hash -ne $lReceiptHash) {
        throw "The selected baseline differs from DAK's retained comparison input. Reports: $lOutPath"
    }
    Get-Content -LiteralPath $lReceiptPath -Raw -Encoding UTF8 | ConvertFrom-Json
}

function Write-AnalysisUpdateDelta($Summary) {
    if ([IO.File]::GetLastWriteTimeUtc($lSummaryPath) -eq $lPreviousSummaryTime) {
        throw "DAK did not publish a current comparison report. Reports: $lOutPath"
    }
    $lIdentifiedOnly = $false
    if ($Summary.status.infrastructure -ne 'complete' -or $Summary.status.coverage -ne 'complete') {
        $lIdentifiedOnly = $true
        Write-Output "ANALYSIS_DELTA_UNAVAILABLE DAK reported infrastructure=$($Summary.status.infrastructure) coverage=$($Summary.status.coverage)."
    }
    try {
        Confirm-DakAnalysisReport
    } catch {
        $lIdentifiedOnly = $true
        Write-Output "ANALYSIS_DELTA_UNAVAILABLE $($_.Exception.Message)"
    }
    $lPrior = Read-AnalysisComparisonBaseline
    $lReportDelta = Get-Content -LiteralPath $lDeltaPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $lVersion = $lPrior.PSObject.Properties['version']
    if ($null -eq $lVersion -or $lVersion.Value -lt 5) {
        $lVersionLabel = if ($null -eq $lVersion) { '(unversioned)' } else { $lVersion.Value }
        Write-LegacyAnalysisFindingDelta $lReportDelta $lVersionLabel
    } else {
        $lUpdateComparison = Get-AnalysisFindingDelta $lPrior $Summary $lReportDelta $lOutPath
        Write-AnalysisFindingDelta $lUpdateComparison -IdentifiedOnly:$lIdentifiedOnly
    }
}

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

$lHasBaseline = Test-Path -LiteralPath $lBaselinePath -PathType Leaf
if (-not $UpdateBaseline -and -not $lHasBaseline) {
    throw "Static-analysis baseline not found: $lBaselinePath. Use -UpdateBaseline to establish it intentionally."
}
if ($UpdateBaseline -and $lHasBaseline) {
    $lBaselineInputHash = (Get-FileHash -LiteralPath $lBaselinePath).Hash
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

$lSummaryPath = Join-Path $lOutPath 'summary.json'
$lPreviousSummaryTime = [IO.File]::GetLastWriteTimeUtc($lSummaryPath)
Write-Output "Analyzing $lProject [$Platform|$Config]"
if ($UpdateBaseline -and -not $lHasBaseline) {
    Write-Output 'ANALYSIS_DELTA no_previous_baseline'
}
$lExitCode = 0
Invoke-DakAnalysis $lArguments ([ref]$lExitCode)

$lDeltaPath = Join-Path $lOutPath 'delta.json'
$lNativeMismatch = $false
$lFailure = "DAK static analysis failed with exit code $lExitCode. Reports: $lOutPath"
if ($lExitCode -ne 0) {
    if (-not $UpdateBaseline -and $lExitCode -eq 3 -and
        [IO.File]::GetLastWriteTimeUtc($lSummaryPath) -ne $lPreviousSummaryTime) {
        try {
            # Read reasons only with a current, evaluated policy failure.
            $lSummary = Get-Content -LiteralPath $lSummaryPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($lSummary.status.policy -eq 'fail' -and (Test-Path -LiteralPath $lDeltaPath -PathType Leaf)) {
                $lDelta = Get-Content -LiteralPath $lDeltaPath -Raw -Encoding UTF8 | ConvertFrom-Json
                $lFailure += " Gate reasons: $($lDelta.gate.reasons -join '; ')"
                $lNativeMismatch = $lDelta.gate.reasons -cmatch '^Baseline compatibility mismatch: [0-9a-f]{64} -> [0-9a-f]{64}$'
            }
        } catch {
            Write-Warning "Could not read DAK gate diagnostics: $($_.Exception.Message)"
        }
    }
    if (-not $lNativeMismatch) { throw $lFailure }
}

if (-not (Test-Path -LiteralPath $lSummaryPath -PathType Leaf)) {
    throw "Static analysis summary not found: $lSummaryPath"
}

if (-not $lNativeMismatch) {
    $lSummary = Get-Content -LiteralPath $lSummaryPath -Raw -Encoding UTF8 | ConvertFrom-Json
}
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

$lExpectedPolicy = if ($UpdateBaseline) { 'not_evaluated' } elseif ($lNativeMismatch) { 'fail' } else { 'pass' }
if ($lSummary.status.policy -ne $lExpectedPolicy) {
    throw "DAK static-analysis policy did not pass: $($lSummary.status.policy)"
}

$lUnknown = $lSummary.counts.unknown.total
if ($lUnknown -ne 0) {
    throw "DAK retained $lUnknown findings with unknown ownership."
}

if (-not $UpdateBaseline) {
    Confirm-DakAnalysisReport
}

$lGateStatus = $lSummary.status.policy
$lGateDetail = ''
if ($lNativeMismatch) {
    if ($lSummary.status.infrastructure -ne 'complete' -or $lSummary.status.coverage -ne 'complete' -or
        [IO.File]::GetLastWriteTimeUtc($lSummaryPath) -eq $lPreviousSummaryTime) {
        throw "DAK static-analysis comparison requires a current report with complete infrastructure and coverage. Reports: $lOutPath"
    }

    . (Join-Path $PSScriptRoot 'static-analysis-delta.ps1')
    $lBaseline = Read-AnalysisComparisonBaseline
    $lComparison = Get-AnalysisFindingDelta $lBaseline $lSummary $lDelta $lOutPath
    Write-AnalysisFindingDelta $lComparison

    $lBefore = $lBaseline.compatibility
    $lAfter = $lSummary.compatibility
    $lChangedFields = @(Get-AnalysisContextChange $lBefore.context $lAfter.context)
    $lChangedText = $lChangedFields -join ','

    # The verified DAK reasons already apply the recorded ownership, path filters and limits.
    # A sole compatibility reason means the same findings pass under a compatible baseline.
    $lLimits = $lDelta.gate.limits
    $lPalAllowance = [Math]::Max(0L, [long]$lLimits.new_pal_strong)
    $lFiAllowance = [Math]::Max(0L, [long]$lLimits.new_fi_w)
    $lPolicyNew = [Math]::Max(0L, ([long]$lDelta.pascal_analyzer.new_strong_count - $lPalAllowance)) +
        [Math]::Max(0L, ([long]$lDelta.fixinsight.new_w_count - $lFiAllowance))
    $lTotalNew = if ($lComparison.HasUnidentifiedFindings) { 'unknown' } else { $lComparison.Findings.Count }
    Write-Output "ANALYSIS_POLICY_DELTA policy_new=$lPolicyNew new_findings=$lTotalNew"

    $lRejection = Get-AnalysisDriftRejection $lBefore $lAfter $lChangedFields $lDelta.gate.reasons
    if ($lRejection) {
        Write-Output "ANALYSIS_COMPATIBILITY fields=$lChangedText rejected=$lRejection"
        throw "$lFailure Drift rejected: $lRejection"
    }
    Write-Output "ANALYSIS_COMPATIBILITY fields=$lChangedText. Use -UpdateBaseline to refresh the baseline."
    $lGateStatus = 'pass'
    $lGateDetail = " compatibility=drift policy_new=$lPolicyNew new_findings=$lTotalNew"
} elseif ($UpdateBaseline -and $lHasBaseline) {
    . (Join-Path $PSScriptRoot 'static-analysis-delta.ps1')
    try {
        Write-AnalysisUpdateDelta $lSummary
    } catch {
        Write-Output "ANALYSIS_DELTA_UNAVAILABLE $($_.Exception.Message)"
    }
    if ((Get-FileHash -LiteralPath $lBaselinePath).Hash -ne $lBaselineInputHash) {
        throw 'The selected baseline changed during analysis.'
    }
    # Replay the retained run after publishing the available delta. DAK writes the JSON and Markdown.
    Invoke-DakAnalysis @('analyze-report', '--out', $lOutPath, '--update-baseline') ([ref]$lExitCode)
    if ($lExitCode -ne 0) {
        throw "DAK baseline update failed with exit code $lExitCode. Reports: $lOutPath"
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
Write-Output "ANALYSIS_GATE status=$lGateStatus baseline=$lBaselinePath updated=$($UpdateBaseline.IsPresent)$lGateDetail"
Write-Output "ANALYSIS_TOOL dak_sha256=$lDakHash dak_head=$lDakHead"
Write-Output "ANALYSIS_POLICY fixinsight_ignored_codes=$lIgnoredFixInsightCodes"
Write-Output "ANALYSIS_ARTIFACTS $lOutPath"
Write-Output 'ANALYSIS_OK'
