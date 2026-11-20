$ErrorActionPreference = 'Stop'

Describe 'Repository static-analysis wrapper contract' {
    BeforeAll {
        $script:lScriptPath = Join-Path (Split-Path -Parent $PSScriptRoot) 'analyze.ps1'
        $script:lFakeDak = Join-Path $TestDrive 'fake-dak.ps1'

        @'
$command = $args[0]
$outIndex = [array]::IndexOf($args, '--out')
if ($outIndex -lt 0 -or $args[$outIndex + 1] -ne (Join-Path $PSScriptRoot 'output with spaces')) { exit 2 }
$outPath = $args[$outIndex + 1]
if ($command -eq 'analyze-report' -and $args -contains '--verify') {
    if ($env:A11Y_TEST_DAK_CASE -in 'bad-verification', 'drift-bad-verification', 'update-bad-verification') { exit 3 }
    Write-Output 'DAK_FIXTURE_VERIFIED'
    exit 0
}
if ($env:DAK_BASELINE -ne (Join-Path $PSScriptRoot 'baseline with spaces.json')) { exit 2 }
if ($command -eq 'analyze-report' -and $args -contains '--update-baseline') {
    if ($env:DAK_GATE -ne '0' -or $env:DAK_CI -ne '0') { exit 2 }
    Set-Content -LiteralPath $env:DAK_BASELINE -Value 'updated baseline'
    Set-Content -LiteralPath ([IO.Path]::ChangeExtension($env:DAK_BASELINE, '.md')) -Value 'review notes'
    exit 0
}
if ($command -ne 'analyze') { exit 2 }
if ($env:A11Y_TEST_DAK_CASE -eq 'stale') { exit 3 }

$null = New-Item -ItemType Directory -Path $outPath -Force
$policy = 'pass'
$schema = 3
$palStatus = 'complete'
$unknown = 0
$exitCode = 0
$exeHash = 'd' * 64
$testCase = $env:A11Y_TEST_DAK_CASE
$update = $testCase -like 'update*'
$newFinding = $update -or $testCase -in 'drift-new', 'drift-project-new', 'drift-strong', 'drift-allowance', 'drift-filter', 'drift-growth'
$strongFinding = $testCase -in 'drift-strong', 'drift-allowance', 'drift-filter'
$extraFindings = $testCase -eq 'drift-additions'
$nonWarning = $testCase -in 'drift-unidentified', 'update-unidentified'
$head = 'test-head'
$projectHash = 'c' * 64
$compilerConfig = 'Release'
$coverage = 'complete'
switch ($env:A11Y_TEST_DAK_CASE) {
    { $update } {
        if ($env:DAK_GATE -ne '0' -or $env:DAK_CI -ne '0' -or $env:DAK_UPDATE_BASELINE -ne '0') { exit 2 }
        $policy = 'not_evaluated'
        if ($testCase -eq 'update-incomplete-coverage') { $coverage = 'incomplete' }
    }
    { $_ -like 'drift-*' -or $_ -eq 'incompatible' } {
        $policy = 'fail'
        $exitCode = 3
        $head = 'new-head'
        if ($testCase -in 'drift-project', 'drift-project-new', 'drift-compiler') { $head = 'test-head' }
        if ($testCase -in 'drift-project', 'drift-project-new', 'drift-both') { $projectHash = 'e' * 64 }
        if ($testCase -eq 'drift-compiler') { $compilerConfig = 'Debug' }
        if ($testCase -eq 'drift-empty-exe') { $exeHash = '' }
        if ($testCase -eq 'incompatible') { $exeHash = 'f' * 64 }
    }
    'bad-policy' { $policy = 'fail' }
    'bad-schema' { $schema = 99 }
    'partial-analyzer' { $palStatus = 'partial' }
    'unknown-owner' { $unknown = 1 }
}
if (-not $update -and
    ($env:DAK_GATE -ne '1' -or $env:DAK_UPDATE_BASELINE -ne '0')) { exit 2 }

$context = [ordered]@{
    compiler = [ordered]@{ config = $compilerConfig; platform = 'Win32' }
    dak = [ordered]@{ executable_sha256 = $exeHash; head = $head }
    project_manifest_sha256 = $projectHash
}
if ($testCase -eq 'drift-missing-exe') { $context.dak.Remove('executable_sha256') }
$sha256 = [Security.Cryptography.SHA256]::Create()
try {
    $contextJson = ConvertTo-Json -InputObject $context -Depth 10 -Compress
    $newHash = [BitConverter]::ToString($sha256.ComputeHash([Text.Encoding]::UTF8.GetBytes($contextJson))).Replace('-', '').ToLowerInvariant()
} finally {
    $sha256.Dispose()
}
if ($testCase -eq 'drift-bad-context') { $newHash = 'b' * 64 }
$compatibility = @{ context = $context; sha256 = $newHash }
$total = 5
$fiProject = 1
$fiRepository = 1
$palProject = 3
if (($policy -eq 'fail' -and $exitCode -eq 3) -or $update) {
    $baseline = Get-Content -LiteralPath $env:DAK_BASELINE -Raw | ConvertFrom-Json
    Copy-Item -LiteralPath $env:DAK_BASELINE -Destination (Join-Path $outPath 'baseline.comparison.json')
    $oldHash = $baseline.compatibility.sha256
    $reason = "Baseline compatibility mismatch: $oldHash -> $newHash"
    $delta = @{
        baseline = @{ compatibility = $baseline.compatibility }
        current = @{ compatibility = $compatibility }
        gate = @{
            enabled = -not $update
            pass = $update
            reasons = @($reason | Where-Object { -not $update })
            preflight_reasons = @()
            limits = @{
                new_pal_strong = [int]($testCase -eq 'drift-allowance')
                new_fi_w = 0
                pal_warning_increase = $null
                fi_total_increase = $null
            }
        }
        fixinsight = @{
            comparison_version = 1
            new_w_count = [int]$extraFindings
            occurrence_counts = @{ baseline = 1; current = [int]$extraFindings; exact = 0; relocated = 0; new = [int]$extraFindings; removed = 1 }
        }
        pascal_analyzer = @{
            comparison_version = 1
            new_strong_count = [int]($strongFinding -and $testCase -ne 'drift-filter')
            occurrence_counts = @{
                baseline = 1; current = (1 + [int]$newFinding + [int]$extraFindings); exact = 0
                relocated = 1; new = ([int]$newFinding + [int]$extraFindings); removed = 0
            }
        }
    }
    if ($testCase -eq 'drift-preflight') {
        $delta.gate.preflight_reasons = @('Incomplete coverage fixture')
        $delta.gate.reasons += $delta.gate.preflight_reasons
    }
    if ($testCase -eq 'drift-strong') { $delta.gate.reasons += 'New PAL strong warnings: 1 > 0' }
    if ($extraFindings) { $delta.gate.reasons += 'New FixInsight W-findings: 1 > 0' }
    if ($testCase -eq 'drift-filter') {
        $delta.gate.path_filter = @{ include = @(); exclude = @('src/example.pas') }
    }
    if ($testCase -eq 'drift-growth') {
        $delta.gate.limits.pal_warning_increase = 0
        $delta.pascal_analyzer.gated_warnings_delta = 1
        $delta.gate.reasons += 'PAL warnings increase: 1 > 0'
    }
    if ($testCase -eq 'drift-bad-count') { $delta.pascal_analyzer.occurrence_counts.new = 1 }
    if ($testCase -eq 'update-legacy') {
        $delta.fixinsight.Remove('comparison_version')
        $delta.fixinsight.Remove('occurrence_counts')
        $delta.fixinsight.new_w = @()
        $delta.pascal_analyzer.Remove('comparison_version')
        $delta.pascal_analyzer.Remove('occurrence_counts')
        $delta.pascal_analyzer.new_strong = @()
        $delta.pascal_analyzer.new_warnings_count = 1
        $delta.pascal_analyzer.new_warnings_preview = @(('[Legacy warning rule] Example:23 - Regression caf' + [char]0xe9))
    }
    ConvertTo-Json -InputObject $delta -Depth 10 | Set-Content -LiteralPath (Join-Path $outPath 'delta.json')
    $null = New-Item -ItemType Directory -Path (Join-Path $outPath 'fixinsight'), (Join-Path $outPath 'pascal-analyzer') -Force
    Set-Content -LiteralPath (Join-Path $outPath 'fixinsight/fi-findings.jsonl') -Value ''
    $pal = [ordered]@{
        report_projection = 'actionable'; severity = 'warning'; normalized_rule = 'PAL.W001'
        module = 'Example'; line = 22; message = ('Regression caf' + [char]0xe9); id = 'Example.Run'
        kind = 'Procedure'; path = 'src/example.pas'
        source_anchor = @{ version = 1; path = 'src/example.pas'; window_sha256 = ('a' * 64) }
    }
    $palLines = @(ConvertTo-Json -InputObject $pal -Depth 5 -Compress)
    if ($newFinding) {
        if ($strongFinding) {
            $pal.severity = 'strong-warning'
            $pal.normalized_rule = 'PAL.S001'
        }
        $pal.line = 23
        $palLines += ConvertTo-Json -InputObject $pal -Depth 5 -Compress
    }
    if ($extraFindings) {
        $pal.severity = 'optimization'
        $pal.normalized_rule = 'PAL.O001'
        $pal.line = 24
        $palLines += ConvertTo-Json -InputObject $pal -Depth 5 -Compress
        '{"report_projection":"actionable","kind":"W","code":"W500","normalized_rule":"FI.W500","path":"src/second.pas","line":15,"col":1,"message":"New FixInsight warning"}' |
            Set-Content -LiteralPath (Join-Path $outPath 'fixinsight/fi-findings.jsonl') -Encoding UTF8
    }
    if ($nonWarning) {
        '{"report_projection":"actionable","kind":"O","code":"O802","normalized_rule":"FI.O802","path":"src/second.pas","line":15,"col":1,"message":"Unidentified FixInsight optimization"}' |
            Set-Content -LiteralPath (Join-Path $outPath 'fixinsight/fi-findings.jsonl') -Encoding UTF8
    }
    Set-Content -LiteralPath (Join-Path $outPath 'pascal-analyzer/pal-findings.jsonl') -Encoding UTF8 -Value $palLines
    $palProject = $palLines.Count
    $fiProject = [int]$extraFindings + [int]$nonWarning
    $total = $palProject + $fiProject
    $fiRepository = 0
}
$compatibilityJson = ConvertTo-Json -InputObject $compatibility -Depth 10 -Compress
@"
{
  "schema_version": $schema,
  "status": {
    "finalization": "complete",
    "infrastructure": "complete",
    "coverage": "$coverage",
    "ownership_resolution": "complete",
    "postprocessor": "complete",
    "policy": "$policy"
  },
  "analyzers": {
    "fixinsight": { "status": "complete" },
    "pascal_analyzer": { "status": "$palStatus" }
  },
  "counts": {
    "actionable": {
      "total": $total,
      "fixinsight": { "ownership": { "project": $fiProject, "repository": $fiRepository }, "total": $($fiProject + $fiRepository) },
      "pascal_analyzer": { "ownership": { "project": $palProject, "repository": 0 }, "strong_warnings": 1, "total": $palProject }
    },
    "external": { "pascal_analyzer": { "total": 20 } },
    "ignored": { "total": 4 },
    "advisory_metrics": { "total": 2 },
    "unknown": { "total": $unknown }
  },
  "compatibility": $compatibilityJson
}
"@ | Set-Content -LiteralPath (Join-Path $outPath 'summary.json')
exit $exitCode
'@ | Set-Content -LiteralPath $script:lFakeDak
    }

    BeforeEach {
        $lNames = @('DAK_EXE', 'DAK_BASELINE', 'DAK_GATE', 'DAK_CI', 'DAK_UPDATE_BASELINE', 'A11Y_TEST_DAK_CASE')
        $script:lPreviousEnvironment = @{}
        foreach ($lName in $lNames) {
            $script:lPreviousEnvironment[$lName] = [Environment]::GetEnvironmentVariable($lName, 'Process')
        }

        $env:DAK_EXE = $script:lFakeDak
        $env:DAK_BASELINE = 'caller-baseline.json'
        $env:DAK_GATE = 'caller-gate'
        $env:DAK_CI = '1'
        $env:DAK_UPDATE_BASELINE = 'caller-update'
        $env:A11Y_TEST_DAK_CASE = 'gate'
        $script:lOutPath = Join-Path $TestDrive 'output with spaces'
        $script:lBaselinePath = Join-Path $TestDrive 'baseline with spaces.json'
        $script:lBaselineMarkdown = [IO.Path]::ChangeExtension($script:lBaselinePath, '.md')
        $lContext = [ordered]@{
            compiler = [ordered]@{ config = 'Release'; platform = 'Win32' }
            dak = [ordered]@{ executable_sha256 = 'd' * 64; head = 'test-head' }
            project_manifest_sha256 = 'c' * 64
        }
        $lSha256 = [Security.Cryptography.SHA256]::Create()
        try {
            $lContextJson = ConvertTo-Json -InputObject $lContext -Depth 10 -Compress
            $lFingerprint = [BitConverter]::ToString($lSha256.ComputeHash([Text.Encoding]::UTF8.GetBytes($lContextJson))).Replace('-', '').ToLowerInvariant()
        } finally {
            $lSha256.Dispose()
        }
        $lBaseline = @{
            version = 5
            compatibility = @{
                sha256 = $lFingerprint
                context = $lContext
            }
            fixinsight = @{ total = 1 }
            pascal_analyzer = @{ totals = @{ total = 1 } }
            fi_occurrences = ,@(('1' * 40), 100, $null)
            pal_occurrences = ,@('7d9ea56c9880c9f70e6d3c174c08f70bdfb7762c', 12, '16fe31ca653d3958aa3552d1d55324f4a50df1043a91edc5ede757eb2702d5ec')
        }
        ConvertTo-Json -InputObject $lBaseline -Depth 10 | Set-Content -LiteralPath $script:lBaselinePath
        $script:lBaselineHash = (Get-FileHash -LiteralPath $script:lBaselinePath).Hash
        Set-Content -LiteralPath $script:lBaselineMarkdown -Value 'existing review notes'
    }

    AfterEach {
        foreach ($lName in $script:lPreviousEnvironment.Keys) {
            [Environment]::SetEnvironmentVariable($lName, $script:lPreviousEnvironment[$lName], 'Process')
        }
    }

    It 'verifies the native report and emits the gate receipts without changing the baseline' {
        $lOutput = & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath
        $lOutput | Should -Contain 'DAK_FIXTURE_VERIFIED'
        $lOutput | Should -Contain 'ANALYSIS_SCHEMA version=3'
        $lOutput | Should -Contain 'ANALYSIS_COUNTS actionable_total=5 fixinsight_owned=2 pal_owned=3 pal_strong=1'
        $lOutput | Should -Contain 'ANALYSIS_PROJECTIONS ignored=4 external_pal=20 advisory_metrics=2 unknown=0'
        $lOutput | Should -Contain "ANALYSIS_GATE status=pass baseline=$script:lBaselinePath updated=False"
        $lOutput | Should -Contain 'ANALYSIS_OK'
        (Get-FileHash -LiteralPath $script:lBaselinePath).Hash | Should -Be $script:lBaselineHash
        Get-Content -LiteralPath $script:lBaselineMarkdown | Should -Be 'existing review notes'
        $env:DAK_BASELINE | Should -Be 'caller-baseline.json'
        $env:DAK_GATE | Should -Be 'caller-gate'
        $env:DAK_UPDATE_BASELINE | Should -Be 'caller-update'
    }

    It 'prints the delta before updating the selected baseline through DAK' {
        $env:A11Y_TEST_DAK_CASE = 'update'
        $lOutput = & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath -UpdateBaseline |
            ForEach-Object {
                if ($_ -like 'ANALYSIS_DELTA *' -or $_ -like 'ANALYSIS_NEW *') {
                    (Get-FileHash -LiteralPath $script:lBaselinePath).Hash | Should -Be $script:lBaselineHash
                }
                $_
            }
        $lOutput | Should -Contain 'ANALYSIS_DELTA new_findings=1 removed_findings=1'
        $lOutput | Should -Contain ('ANALYSIS_NEW [PAL.W001] src/example.pas:23 (Example.Run) Regression caf' + [char]0xe9)
        $lOutput | Should -Contain "ANALYSIS_GATE status=not_evaluated baseline=$script:lBaselinePath updated=True"
        $lOutput | Should -Contain 'ANALYSIS_OK'
        $lOutput | Should -Contain 'DAK_FIXTURE_VERIFIED'
        Get-Content -LiteralPath $script:lBaselinePath | Should -Be 'updated baseline'
        Get-Content -LiteralPath $script:lBaselineMarkdown | Should -Be 'review notes'
        $env:DAK_CI | Should -Be '1'
    }

    It 'prints the available delta and continues <Scenario>' -TestCases @(
        @{ Scenario = 'update-unidentified'; Unavailable = '*FixInsight non-W identities*'; Removed = '1' }
        @{ Scenario = 'update-legacy'; Unavailable = '*baseline version 4*'; Removed = 'unknown' }
        @{ Scenario = 'update-incomplete-coverage'; Unavailable = '*coverage=incomplete*'; Removed = '1' }
        @{ Scenario = 'update-bad-verification'; Unavailable = '*artifact verification failed with exit code 3*'; Removed = '1' }
    ) {
        $lBaseline = Get-Content -LiteralPath $script:lBaselinePath -Raw | ConvertFrom-Json
        if ($Scenario -eq 'update-legacy') { $lBaseline.version = 4 }
        if ($Scenario -eq 'update-unidentified') { $lBaseline.fixinsight.total = 2 }
        ConvertTo-Json -InputObject $lBaseline -Depth 10 | Set-Content -LiteralPath $script:lBaselinePath
        $lHash = (Get-FileHash -LiteralPath $script:lBaselinePath).Hash
        $env:A11Y_TEST_DAK_CASE = $Scenario
        $lOutput = & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath -UpdateBaseline |
            ForEach-Object {
                if ($_ -like 'ANALYSIS_DELTA*' -or $_ -like 'ANALYSIS_NEW *') {
                    (Get-FileHash -LiteralPath $script:lBaselinePath).Hash | Should -Be $lHash
                }
                $_
            }
        $lOutput | Should -Contain "ANALYSIS_DELTA identified_new_findings=1 identified_removed_findings=$Removed"
        @($lOutput | Where-Object { $_ -like 'ANALYSIS_DELTA_UNAVAILABLE *' -and $_ -like $Unavailable }).Count | Should -Be 1
        @($lOutput | Where-Object { $_ -like 'ANALYSIS_NEW *Regression caf*' }).Count | Should -Be 1
        $lOutput | Should -Contain "ANALYSIS_GATE status=not_evaluated baseline=$script:lBaselinePath updated=True"
        Get-Content -LiteralPath $script:lBaselinePath | Should -Be 'updated baseline'
        Get-Content -LiteralPath $script:lBaselineMarkdown | Should -Be 'review notes'
    }

    It 'passes benign <Scenario> with no new findings and preserves both baseline files' -TestCases @(
        @{ Scenario = 'drift-head'; Fields = 'dak.head' }
        @{ Scenario = 'drift-project'; Fields = 'project_manifest_sha256' }
        @{ Scenario = 'drift-both'; Fields = 'dak.head,project_manifest_sha256' }
    ) {
        $env:A11Y_TEST_DAK_CASE = $Scenario
        $lOutput = & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath
        $lOutput | Should -Contain "ANALYSIS_GATE status=pass baseline=$script:lBaselinePath updated=False compatibility=drift policy_new=0 new_findings=0"
        $lOutput | Should -Contain 'ANALYSIS_DELTA new_findings=0 removed_findings=1'
        $lOutput | Should -Contain "ANALYSIS_COMPATIBILITY fields=$Fields. Use -UpdateBaseline to refresh the baseline."
        $lOutput | Should -Contain 'DAK_FIXTURE_VERIFIED'
        (Get-FileHash -LiteralPath $script:lBaselinePath).Hash | Should -Be $script:lBaselineHash
        Get-Content -LiteralPath $script:lBaselineMarkdown | Should -Be 'existing review notes'
    }

    It 'passes <Scenario> and lists the new finding allowed by native policy' -TestCases @(
        @{ Scenario = 'drift-new'; Rule = 'PAL.W001' }
        @{ Scenario = 'drift-project-new'; Rule = 'PAL.W001' }
        @{ Scenario = 'drift-allowance'; Rule = 'PAL.S001' }
        @{ Scenario = 'drift-filter'; Rule = 'PAL.S001' }
    ) {
        $env:A11Y_TEST_DAK_CASE = $Scenario
        $lOutput = & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath
        $lOutput | Should -Contain "ANALYSIS_GATE status=pass baseline=$script:lBaselinePath updated=False compatibility=drift policy_new=0 new_findings=1"
        $lOutput | Should -Contain 'ANALYSIS_DELTA new_findings=1 removed_findings=1'
        $lOutput | Should -Contain ("ANALYSIS_NEW [$Rule] src/example.pas:23 (Example.Run) Regression caf" + [char]0xe9)
        (Get-FileHash -LiteralPath $script:lBaselinePath).Hash | Should -Be $script:lBaselineHash
    }

    It 'rejects <Scenario> after printing the comparison' -TestCases @(
        @{ Scenario = 'incompatible'; NewFindings = 0; PolicyNew = 0; Reason = '*non-benign compatibility fields: dak.executable_sha256*'; Rule = '' }
        @{ Scenario = 'drift-compiler'; NewFindings = 0; PolicyNew = 0; Reason = '*non-benign compatibility fields: compiler*'; Rule = '' }
        @{ Scenario = 'drift-empty-exe'; NewFindings = 0; PolicyNew = 0; Reason = '*missing DAK executable hash*'; Rule = '' }
        @{ Scenario = 'drift-missing-exe'; NewFindings = 0; PolicyNew = 0; Reason = '*missing DAK executable hash*'; Rule = '' }
        @{ Scenario = 'drift-bad-context'; NewFindings = 0; PolicyNew = 0; Reason = '*current compatibility fingerprint does not match its context*'; Rule = '' }
        @{ Scenario = 'drift-strong'; NewFindings = 1; PolicyNew = 1; Reason = '*New PAL strong warnings: 1 > 0*'; Rule = 'PAL.S001' }
        @{ Scenario = 'drift-growth'; NewFindings = 1; PolicyNew = 0; Reason = '*PAL warnings increase: 1 > 0*'; Rule = 'PAL.W001' }
        @{ Scenario = 'drift-preflight'; NewFindings = 0; PolicyNew = 0; Reason = '*Incomplete coverage fixture*'; Rule = '' }
    ) {
        $env:A11Y_TEST_DAK_CASE = $Scenario
        $lOutput = [System.Collections.Generic.List[string]]::new()
        {
            & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath |
                ForEach-Object { $lOutput.Add($_) }
        } | Should -Throw $Reason
        $lOutput | Should -Contain "ANALYSIS_DELTA new_findings=$NewFindings removed_findings=1"
        $lOutput | Should -Contain "ANALYSIS_POLICY_DELTA policy_new=$PolicyNew new_findings=$NewFindings"
        if ($PolicyNew -eq 0 -and $Scenario -notin 'drift-growth', 'drift-preflight') {
            @($lOutput | Where-Object { $_ -like 'ANALYSIS_COMPATIBILITY *' -and $_ -like $Reason }).Count | Should -Be 1
        }
        $lOutput | Should -Not -Contain 'ANALYSIS_OK'
        if ($NewFindings -gt 0) {
            $lOutput | Should -Contain ("ANALYSIS_NEW [$Rule] src/example.pas:23 (Example.Run) Regression caf" + [char]0xe9)
        }
        (Get-FileHash -LiteralPath $script:lBaselinePath).Hash | Should -Be $script:lBaselineHash
        $env:DAK_GATE | Should -Be 'caller-gate'
    }

    It 'does not apply the drift exception to a previous report in the same output directory' {
        $env:A11Y_TEST_DAK_CASE = 'drift-head'
        $null = & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath

        $env:A11Y_TEST_DAK_CASE = 'stale'
        {
            & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath
        } | Should -Throw '*failed with exit code 3*'
    }

    It 'prints new FixInsight warnings and PAL optimizations even when they are absent from the native preview' {
        $env:A11Y_TEST_DAK_CASE = 'drift-additions'
        $lOutput = [System.Collections.Generic.List[string]]::new()
        {
            & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath |
                ForEach-Object { $lOutput.Add($_) }
        } | Should -Throw '*New FixInsight W-findings: 1 > 0*'
        $lOutput | Should -Contain 'ANALYSIS_DELTA new_findings=2 removed_findings=1'
        $lOutput | Should -Contain 'ANALYSIS_POLICY_DELTA policy_new=1 new_findings=2'
        $lOutput | Should -Contain 'ANALYSIS_NEW [FI.W500] src/second.pas:15 New FixInsight warning'
        $lOutput | Should -Contain ('ANALYSIS_NEW [PAL.O001] src/example.pas:24 (Example.Run) Regression caf' + [char]0xe9)
    }

    It 'uses the verified policy when the total finding delta is unavailable' {
        $lBaseline = Get-Content -LiteralPath $script:lBaselinePath -Raw | ConvertFrom-Json
        $lBaseline.fixinsight.total = 2
        ConvertTo-Json -InputObject $lBaseline -Depth 10 | Set-Content -LiteralPath $script:lBaselinePath
        $lHash = (Get-FileHash -LiteralPath $script:lBaselinePath).Hash
        $env:A11Y_TEST_DAK_CASE = 'drift-unidentified'
        $lOutput = & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath
        $lOutput | Should -Contain "ANALYSIS_GATE status=pass baseline=$script:lBaselinePath updated=False compatibility=drift policy_new=0 new_findings=unknown"
        $lOutput | Should -Contain 'ANALYSIS_DELTA identified_new_findings=0 identified_removed_findings=1'
        $lOutput | Should -Contain 'ANALYSIS_DELTA_UNAVAILABLE FixInsight non-W identities are absent from the baseline (before=1 after=1).'
        (Get-FileHash -LiteralPath $script:lBaselinePath).Hash | Should -Be $lHash
    }

    It 'fails closed on <Scenario>' -TestCases @(
        @{ Scenario = 'bad-verification'; Expected = '*artifact verification failed*' }
        @{ Scenario = 'drift-bad-verification'; Expected = '*artifact verification failed*' }
        @{ Scenario = 'drift-bad-count'; Expected = '*disagrees with DAK*' }
        @{ Scenario = 'bad-schema'; Expected = '*Unsupported DAK static-analysis schema: 99*' }
        @{ Scenario = 'partial-analyzer'; Expected = '*did not complete*' }
        @{ Scenario = 'bad-policy'; Expected = '*policy did not pass: fail*' }
        @{ Scenario = 'unknown-owner'; Expected = '*1 findings with unknown ownership*' }
    ) {
        $env:A11Y_TEST_DAK_CASE = $Scenario
        {
            & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath
        } | Should -Throw $Expected
    }
}
