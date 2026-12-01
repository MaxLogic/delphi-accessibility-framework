# Static-analysis audit, 2026-07-19

## Policy

Normal actionable reports cover project and repository code only. Third-party
findings remain visible as separate coverage totals but are not work items for
this repository.

- FixInsight retains the complete raw report while the actionable projection
  excludes the two installed DUnitX source roots by path.
- FixInsight complexity and style-only rules `C101`, `C102`, `C103`, `O801`,
  `O803`, `O804`, and `W528` remain available in the raw report but are omitted
  from the actionable report.
- PAL continues to parse TMS source because excluding it with `/X` removes
  semantic information needed at our call sites.
- Reviewed PAL false positives use line-specific `PALOFF` markers with the
  applicable section code and a reason. No PAL report category is disabled
  globally.

## Ownership correction

PAL warning rows identify a module and line, not a source filename. The same
run's `Modules.xml` does provide the full filename. Joining those reports
resolved all 7,558 formerly unknown findings to installed TMS VCL UI Pack
source, with zero missing or project-owned resolutions.

DelphiAIKit schema v3 now performs that join centrally before report policy is
applied. `scripts\analyze.ps1` consumes its actionable, ignored, external,
advisory-metric, and unknown projections and no longer duplicates the
`Modules.xml` resolver. Raw JSONL and full SARIF evidence remain complete.

A control run using `/X=F:\TMS-SmartSetUp\Products<+>` removed TMS from PAL's
semantic model and introduced nine false project findings: eight unknown values
written by TMS out parameters and one adapter cast warning. `/X` and `/XF`
therefore remain explicit coverage controls, not automatic ownership filters.

## Reviewed results

The original report contained 269 project-owned and 131 DUnitX FixInsight
findings, plus 467 project-owned and 7,558 pathless TMS PAL findings.

Worthwhile changes:

- renamed six private fields that shadowed ancestor or provider-base fields;
- explicitly initialized three COM navigation helper results and one named-pipe
  reader result;
- documented exact intentional pointer guards, guarded casts, Win32 packing,
  interface/object bridges, external out parameters, lifecycle exits, and test
  output variables with PAL section suppressions.

The final repository entrypoint reports:

- FixInsight: 3 reviewed lifecycle/UI findings (`W508` once and `W515` twice);
- PAL: 298 style/metric findings and zero strong warnings;
- external PAL coverage: 7,558 findings, all resolved to installed TMS source;
- DUnitX FixInsight findings: 0;
- genuinely unresolved findings: 0.

The remaining actionable PAL findings are 137 functions called as procedures, 78
deterministic initializations before out calls, 25 inline-local suggestions, 19
intentional repeat-loop counters, 14 recursive routines, 12 existing interface
parameters where changing `const` would alter signatures, and 13 other
optimization suggestions. None provides a correctness or clarity improvement
worth changing the current code or public API.

## Persistent gate

`scripts\static-analysis-baseline.json` is the reviewed Release Win32 baseline.
The wrapper enables `DAK_GATE=1` for normal runs and consumes schema v3 reports
produced by `DelphiAIKit.exe analyze`. The gate requires both analyzers to
complete, ownership checks to pass, and
`DelphiAIKit.exe analyze-report --out <output> --verify` to succeed. The wrapper
restores the caller's process environment and leaves existing baseline files
alone during normal analysis. A compatible baseline uses DAK's normal gate
verdict.

DAK records `status.policy` in `summary.json` and the effective ownership,
path filters, limits, preflight results and rejection reasons in
`delta.json` under `gate`. Preflight rejects policy configuration errors,
unknown ownership and missing or incomplete requested PAL coverage. The
default finding policy allows zero new PAL strong warnings and zero new
FixInsight W-findings. It counts unmatched occurrences after gate ownership
selection (project and repository by default) and gate path filtering.
`DAK_MAX_NEW_PAL_STRONG` and `DAK_MAX_NEW_FI_W` set the respective allowances.
The optional `DAK_MAX_PAL_WARNING_INCREASE` and `DAK_MAX_FI_TOTAL_INCREASE`
compare the net change in ordinary PAL warnings and total FixInsight
findings across the selected ownership classes. These increases do not use
the gate path filter. Both increase limits are unset by default. Ordinary
PAL warnings and optimizations are informational under the default limits.
DAK inherits caller-provided `DAK_MAX_*`, `DAK_GATE_INCLUDE_PATHS`, and
`DAK_GATE_EXCLUDE_PATHS`. These environment variables affect the effective
limits and path selection recorded for the run.

On a compatibility mismatch, the wrapper computes and prints the actionable
finding delta. It accepts verified drift in `dak.head`,
`project_manifest_sha256`, or both, with the same DAK executable hash, when
the mismatch is DAK's sole rejection reason. All other DAK rejection reasons
still fail the gate, including configured increase limits and preflight
failures. The wrapper lists every identified new finding as information on a
pass. The pass receipt includes `compatibility=drift`, `policy_new` and
`new_findings` and names the changed fields separately. `policy_new` counts
the gate-selected new PAL strong warnings and FixInsight W-findings above
their allowances. `new_findings` counts all new actionable occurrences. DAK's
retained `status.policy` still records its original compatibility rejection.

The comparison consumes DAK version 5 baseline occurrence triples and the
normalized FixInsight and PAL JSONL. It uses DAK's SHA-1 exact fingerprints and
SHA-256 source-anchor keys. In order, it matches the exact fingerprint plus
anchor, the same anchor at a different line, then the historical exact
fingerprint. Each match consumes one baseline occurrence. The PAL historical
fingerprint uses severity, rule, PAL code, module, line, message, identifier
and kind, so its final fallback cannot distinguish different files with the
same module and fingerprint. FixInsight's exact fingerprint uses warning code,
normalized file, line, column and message. Each relocation key includes the
workspace-relative path and captured source-window digest. The wrapper checks
its occurrence counts against DAK's verified report.

The baseline covers all actionable PAL warnings and optimizations and
FixInsight W-findings. FixInsight findings outside the W category have only
aggregate counts. When they exist on both sides, the wrapper prints the
identifiable delta and reports `new_findings=unknown`. The drift verdict still
uses DAK's verified gate reasons, which can evaluate non-W findings through
the optional FixInsight total-increase limit. Older baselines without version 5
occurrence data cannot support a full drift comparison.

`-UpdateBaseline` disables gating for an explicit refresh. For an existing
baseline it prints the available delta before DAK replays the retained run to
write the selected JSON and its Markdown sibling. Missing finding identities,
incomplete coverage, or failed artifact verification produce an
`ANALYSIS_DELTA_UNAVAILABLE` reason alongside any identifiable findings. The
wrapper continues the refresh. For older baselines, DAK can report distinct
new warning fingerprints and finding previews. Individual removals and other
finding kinds remain unavailable in that comparison.
Use `-BaselinePath` with a copy to review or test a refresh separately.

The original audit used the certification tool candidate with executable SHA-256
`627b66844894d4d5840ba8f60812e8edc5e7bf36ff64792fbbbe8e822763b189`.

## Commands

The unfiltered test command runs the main DUnitX suite and the NoTmsAdapter compatibility executable.

```powershell
.\scripts\analyze.ps1 -Config Release -Platform Win32
$lResult = Invoke-Pester -Path .\scripts\tests\analyze.Tests.ps1 -PassThru; if ($lResult.FailedCount -ne 0) { exit 1 }
Invoke-ScriptAnalyzer -Path .\scripts\analyze.ps1 -Severity Warning,Error
.\scripts\test.ps1 -Config Debug -Platform Win32
EncodingFixTool path=. preset=delphi-ai scope=git-changed format=json
git diff --check
```
