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
    if ($env:A11Y_TEST_DAK_CASE -eq 'bad-verification') { exit 3 }
    Write-Output 'DAK_FIXTURE_VERIFIED'
    exit 0
}
if ($command -ne 'analyze') { exit 2 }
if ($env:DAK_BASELINE -ne (Join-Path $PSScriptRoot 'baseline with spaces.json')) { exit 2 }

$null = New-Item -ItemType Directory -Path $outPath -Force
$policy = 'pass'
$schema = 3
$palStatus = 'complete'
$unknown = 0
$exitCode = 0
switch ($env:A11Y_TEST_DAK_CASE) {
    'update' {
        if ($env:DAK_GATE -ne '0' -or $env:DAK_CI -ne '0' -or $env:DAK_UPDATE_BASELINE -ne '1') { exit 2 }
        $policy = 'not_evaluated'
        Set-Content -LiteralPath $env:DAK_BASELINE -Value 'updated baseline'
        Set-Content -LiteralPath ([IO.Path]::ChangeExtension($env:DAK_BASELINE, '.md')) -Value 'review notes'
    }
    'incompatible' {
        $policy = 'fail'
        $exitCode = 3
        Set-Content -LiteralPath (Join-Path $outPath 'delta.json') -Value '{"gate":{"reasons":["Baseline compatibility mismatch: old -> new"]}}'
    }
    'bad-policy' { $policy = 'fail' }
    'bad-schema' { $schema = 99 }
    'partial-analyzer' { $palStatus = 'partial' }
    'unknown-owner' { $unknown = 1 }
}
if ($env:A11Y_TEST_DAK_CASE -ne 'update' -and
    ($env:DAK_GATE -ne '1' -or $env:DAK_UPDATE_BASELINE -ne '0')) { exit 2 }

@"
{
  "schema_version": $schema,
  "status": {
    "finalization": "complete",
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
      "total": 5,
      "fixinsight": { "ownership": { "project": 1, "repository": 1 } },
      "pascal_analyzer": { "ownership": { "project": 3, "repository": 0 }, "strong_warnings": 1 }
    },
    "external": { "pascal_analyzer": { "total": 20 } },
    "ignored": { "total": 4 },
    "advisory_metrics": { "total": 2 },
    "unknown": { "total": $unknown }
  },
  "compatibility": { "context": { "dak": { "executable_sha256": "test-hash", "head": "test-head" } } }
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
        Set-Content -LiteralPath $script:lBaselinePath -Value 'existing baseline'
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
        Get-Content -LiteralPath $script:lBaselinePath | Should -Be 'existing baseline'
        Get-Content -LiteralPath $script:lBaselineMarkdown | Should -Be 'existing review notes'
        $env:DAK_BASELINE | Should -Be 'caller-baseline.json'
        $env:DAK_GATE | Should -Be 'caller-gate'
        $env:DAK_UPDATE_BASELINE | Should -Be 'caller-update'
    }

    It 'updates the selected baseline through DAK even when the caller enables CI gating' {
        $env:A11Y_TEST_DAK_CASE = 'update'
        $lOutput = & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath -UpdateBaseline
        $lOutput | Should -Contain "ANALYSIS_GATE status=not_evaluated baseline=$script:lBaselinePath updated=True"
        $lOutput | Should -Contain 'ANALYSIS_OK'
        $lOutput | Should -Not -Contain 'DAK_FIXTURE_VERIFIED'
        Get-Content -LiteralPath $script:lBaselinePath | Should -Be 'updated baseline'
        Get-Content -LiteralPath $script:lBaselineMarkdown | Should -Be 'review notes'
        $env:DAK_CI | Should -Be '1'
    }

    It 'surfaces the native reason when an incompatible baseline rejects the gate' {
        $env:A11Y_TEST_DAK_CASE = 'incompatible'
        {
            & $script:lScriptPath -OutPath $script:lOutPath -BaselinePath $script:lBaselinePath
        } | Should -Throw '*Baseline compatibility mismatch: old -> new*'
        Get-Content -LiteralPath $script:lBaselinePath | Should -Be 'existing baseline'
        $env:DAK_GATE | Should -Be 'caller-gate'
    }

    It 'fails closed on <Scenario>' -TestCases @(
        @{ Scenario = 'bad-verification'; Expected = '*artifact verification failed*' }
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
