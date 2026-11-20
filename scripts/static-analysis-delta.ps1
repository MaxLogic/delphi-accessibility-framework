# Compare the occurrence credits captured by DAK baseline v5 with normalized JSONL.
# Keep the matching order and identity inputs in sync with Dak.Analysis.PalComparison.pas.
function Get-AnalysisOccurrenceDelta {
    param($BaselineOccurrences, $CurrentOccurrences)

    if ($BaselineOccurrences -isnot [array]) {
        throw 'DAK baseline occurrence array is missing.'
    }
    $lBefore = @(for ($lIndex = 0; $lIndex -lt $BaselineOccurrences.Count; $lIndex++) {
        $lEntry = $BaselineOccurrences[$lIndex]
        if ($lEntry -isnot [array] -or $lEntry.Count -ne 3 -or $lEntry[0] -cnotmatch '^[0-9a-f]{40}$' -or
            ($null -ne $lEntry[2] -and ($lEntry[2] -cnotmatch '^[0-9a-f]{64}$' -or $lEntry[1] -le 0))) {
            throw 'Invalid DAK baseline occurrence.'
        }
        @{ Exact = $lEntry[0]; Line = $lEntry[1]; Anchor = $lEntry[2]; Index = $lIndex; Matched = $false }
    })
    # Use property expressions because occurrence records are hashtables.
    $lOrder = @({ $_.Line }, { $_.Index })
    $lBefore = @($lBefore | Sort-Object -Property $lOrder)
    $lAfter = @($CurrentOccurrences | Sort-Object -Property $lOrder)
    $lRelocated = 0
    foreach ($lPass in 'exact-and-anchor', 'relocated', 'historical-exact') {
        $lCredits = @{}
        foreach ($lEntry in $lBefore) {
            if ($lEntry.Matched) { continue }
            $lKey = Get-AnalysisOccurrenceKey $lEntry $lPass
            if (-not $lKey) { continue }
            if (-not $lCredits.ContainsKey($lKey)) {
                $lCredits[$lKey] = [System.Collections.Generic.List[hashtable]]::new()
            }
            $lCredits[$lKey].Add($lEntry)
        }
        foreach ($lEntry in $lAfter) {
            if ($lEntry.Matched) { continue }
            $lKey = Get-AnalysisOccurrenceKey $lEntry $lPass
            if (-not $lKey -or -not $lCredits.ContainsKey($lKey)) { continue }
            $lBucket = $lCredits[$lKey]
            for ($lIndex = 0; $lIndex -lt $lBucket.Count; $lIndex++) {
                if ($lPass -eq 'relocated' -and $lBucket[$lIndex].Line -eq $lEntry.Line) { continue }
                $lBucket[$lIndex].Matched = $true
                $lBucket.RemoveAt($lIndex)
                $lEntry.Matched = $true
                if ($lPass -eq 'relocated') { $lRelocated++ }
                break
            }
        }
    }
    $lNew = @($CurrentOccurrences | Where-Object { -not $_.Matched } | ForEach-Object { $_.Finding })
    @{
        baseline = $lBefore.Count
        current = $lAfter.Count
        exact = $lAfter.Count - $lNew.Count - $lRelocated
        relocated = $lRelocated
        new = $lNew.Count
        removed = @($lBefore | Where-Object { -not $_.Matched }).Count
        Findings = $lNew
    }
}

function Get-AnalysisOccurrenceKey($Entry, $Pass) {
    switch ($Pass) {
        'exact-and-anchor' { if ($Entry.Anchor) { return "$($Entry.Exact):$($Entry.Anchor)" } }
        'relocated' { return $Entry.Anchor }
        'historical-exact' { return $Entry.Exact }
    }
}

function Get-AnalysisFindingText($Finding, $Names) {
    foreach ($lName in $Names) {
        $lProperty = $Finding.PSObject.Properties[$lName]
        if ($null -eq $lProperty) { '' } else { [string]$lProperty.Value }
    }
}

function ConvertTo-DakCompactJson($Value) {
    $lJson = ConvertTo-Json -InputObject $Value -Depth 30 -Compress
    # DAK uses Python's ensure_ascii=True, including surrogate pairs.
    [regex]::Replace($lJson, '[^\x20-\x7e]', { param($m) '\u{0:x4}' -f [int][char]$m.Value })
}

function Get-AnalysisCompatibilityFingerprint($Context) {
    $lSha256 = [Security.Cryptography.SHA256]::Create()
    try {
        $lBytes = [Text.Encoding]::UTF8.GetBytes((ConvertTo-DakCompactJson $Context))
        [BitConverter]::ToString($lSha256.ComputeHash($lBytes)).Replace('-', '').ToLowerInvariant()
    } finally {
        $lSha256.Dispose()
    }
}

function Get-AnalysisOccurrence($Findings, [switch]$FixInsight) {
    # SHA-1 reproduces DAK's historical identity. It is not an integrity check.
    $lSha1 = [Security.Cryptography.SHA1]::Create()
    $lSha256 = [Security.Cryptography.SHA256]::Create()
    try {
        for ($lIndex = 0; $lIndex -lt $Findings.Count; $lIndex++) {
            $lRow = $Findings[$lIndex]
            if ($FixInsight) {
                $lPath = $lRow.path
                if (-not $lPath) { $lPath = $lRow.file }
                $lExactFields = @($lRow.code, $lPath, $lRow.line, $lRow.col, $lRow.message)
                $lAnchorFields = @(Get-AnalysisFindingText $lRow ('code', 'kind', 'col', 'message'))
            } else {
                $lExactFields = @(Get-AnalysisFindingText $lRow ('severity', 'normalized_rule', 'pal_code', 'module', 'line', 'message', 'id', 'kind'))
                $lAnchorFields = @(Get-AnalysisFindingText $lRow ('severity', 'normalized_rule', 'pal_code', 'module', 'message', 'id', 'kind'))
            }
            $lBytes = [Text.Encoding]::UTF8.GetBytes(($lExactFields -join '|'))
            $lExact = [BitConverter]::ToString($lSha1.ComputeHash($lBytes)).Replace('-', '').ToLowerInvariant()
            $lAnchor = $null
            $lSource = $lRow.PSObject.Properties['source_anchor']
            if ($null -ne $lSource -and $lRow.line -gt 0) {
                $lVersion, $lPath, $lWindow = Get-AnalysisFindingText $lSource.Value ('version', 'path', 'window_sha256')
                if ($lVersion -ceq '1' -and $lWindow) {
                    $lAnchorFields += @($lPath, $lWindow)
                    $lBytes = [Text.Encoding]::UTF8.GetBytes((ConvertTo-DakCompactJson $lAnchorFields))
                    $lAnchor = [BitConverter]::ToString($lSha256.ComputeHash($lBytes)).Replace('-', '').ToLowerInvariant()
                }
            }
            @{ Exact = $lExact; Line = [int]$lRow.line; Anchor = $lAnchor; Index = $lIndex; Matched = $false; Finding = $lRow }
        }
    } finally {
        $lSha1.Dispose()
        $lSha256.Dispose()
    }
}

function Read-ActionableAnalysisFinding($Path) {
    Get-Content -LiteralPath $Path -Encoding UTF8 |
        Where-Object { -not [string]::IsNullOrWhiteSpace($_) } |
        ForEach-Object {
            $lRow = ConvertFrom-Json -InputObject $_
            if ($lRow.report_projection -ceq 'actionable') { $lRow }
        }
}

function Get-AnalysisFindingDelta($Baseline, $Summary, $Delta, $ReportPath) {
    if ($Baseline.version -ne 5 -or $Delta.fixinsight.comparison_version -ne 1 -or
        $Delta.pascal_analyzer.comparison_version -ne 1) {
        throw 'Unsupported DAK occurrence format. The finding delta cannot be verified.'
    }
    $lFi = @(Read-ActionableAnalysisFinding (Join-Path $ReportPath 'fixinsight/fi-findings.jsonl'))
    $lPal = @(Read-ActionableAnalysisFinding (Join-Path $ReportPath 'pascal-analyzer/pal-findings.jsonl'))
    if ($lFi.Count -ne $Summary.counts.actionable.fixinsight.total -or
        $lPal.Count -ne $Summary.counts.actionable.pascal_analyzer.total -or
        $lPal.Count -ne @($lPal | Where-Object { $_.severity -cin 'warning', 'strong-warning', 'optimization' }).Count -or
        $Baseline.pal_occurrences.Count -ne $Baseline.pascal_analyzer.totals.total) {
        throw 'The actionable finding inventory disagrees with DAK totals.'
    }

    $lFiWarnings = @($lFi | Where-Object { $_.kind -ceq 'W' })
    $lFiDelta = Get-AnalysisOccurrenceDelta $Baseline.fi_occurrences @(Get-AnalysisOccurrence $lFiWarnings -FixInsight)
    $lPalDelta = Get-AnalysisOccurrenceDelta $Baseline.pal_occurrences @(Get-AnalysisOccurrence $lPal)
    $lNativeCounts = @($Delta.fixinsight.occurrence_counts, $Delta.pascal_analyzer.occurrence_counts)
    $lWrapperCounts = @($lFiDelta, $lPalDelta)
    for ($lIndex = 0; $lIndex -lt $lNativeCounts.Count; $lIndex++) {
        foreach ($lName in 'baseline', 'current', 'exact', 'relocated', 'new', 'removed') {
            if ($lWrapperCounts[$lIndex][$lName] -ne $lNativeCounts[$lIndex].$lName) {
                throw "The computed finding delta disagrees with DAK occurrence counts ($lName)."
            }
        }
    }
    $lFiOther = @($lFi | Where-Object { $_.kind -cne 'W' })
    $lOldFiOther = $Baseline.fixinsight.total - $lFiDelta.baseline
    if ($lOldFiOther -lt 0) { throw 'Invalid DAK baseline FixInsight total.' }
    # DAK stores only aggregate counts for non-W FixInsight findings.
    $lUnidentified = $lOldFiOther -gt 0 -and $lFiOther.Count -gt 0
    $lNew = $lFiDelta.Findings + $lPalDelta.Findings
    if ($lOldFiOther -eq 0) { $lNew += $lFiOther }
    $lRemoved = $lFiDelta.removed + $lPalDelta.removed
    if ($lFiOther.Count -eq 0) { $lRemoved += $lOldFiOther }
    @{
        Findings = $lNew
        Removed = $lRemoved
        HasUnidentifiedFindings = $lUnidentified
        BaselineFixInsightNonWarnings = $lOldFiOther
        CurrentFixInsightNonWarnings = $lFiOther.Count
    }
}

function Write-AnalysisFindingDelta($Comparison, [switch]$IdentifiedOnly) {
    if ($IdentifiedOnly -or $Comparison.HasUnidentifiedFindings) {
        Write-Output "ANALYSIS_DELTA identified_new_findings=$($Comparison.Findings.Count) identified_removed_findings=$($Comparison.Removed)"
    } else {
        Write-Output "ANALYSIS_DELTA new_findings=$($Comparison.Findings.Count) removed_findings=$($Comparison.Removed)"
    }
    if ($Comparison.HasUnidentifiedFindings) {
        Write-Output "ANALYSIS_DELTA_UNAVAILABLE FixInsight non-W identities are absent from the baseline (before=$($Comparison.BaselineFixInsightNonWarnings) after=$($Comparison.CurrentFixInsightNonWarnings))."
    }
    foreach ($lRow in $Comparison.Findings) {
        $lRule, $lPath, $lFile, $lLine, $lSymbol, $lModule, $lMessage = Get-AnalysisFindingText $lRow ('normalized_rule', 'path', 'file', 'line', 'id', 'module', 'message')
        if (-not $lPath) { $lPath = $lFile }
        if (-not $lPath) { $lPath = $lModule }
        $lLocation = "${lPath}:${lLine}"
        if ($lSymbol) { $lLocation += " ($lSymbol)" }
        Write-Output "ANALYSIS_NEW [$lRule] $lLocation $lMessage"
    }
}

function Write-LegacyAnalysisFindingDelta($Delta, $Version) {
    # Pre-v5 comparisons publish distinct new warning fingerprints and their previews.
    $lNew = $Delta.fixinsight.new_w_count + $Delta.pascal_analyzer.new_strong_count + $Delta.pascal_analyzer.new_warnings_count
    Write-Output "ANALYSIS_DELTA identified_new_findings=$lNew identified_removed_findings=unknown"
    Write-Output "ANALYSIS_DELTA_UNAVAILABLE DAK baseline version $Version lacks occurrence identities for removals and other finding kinds. The reported new count covers distinct warning fingerprints and DAK caps ordinary PAL warning previews."
    foreach ($lFinding in @($Delta.fixinsight.new_w) + @($Delta.pascal_analyzer.new_strong) + @($Delta.pascal_analyzer.new_warnings_preview)) {
        Write-Output "ANALYSIS_NEW $lFinding"
    }
}
