# Static analysis baseline: MaxLogicAccessibilityFramework.Tests

- Timestamp: 2026-11-20T12:42:19
- Baseline file: `F:\projects\MaxLogic\Accessibility-Framework\scripts\static-analysis-baseline.json`
- Summary: `F:\dev-artifacts\runs\Accessibility-Framework-main\orch-20261120-b\W166\regenerate\summary.md`
- Context: platform=Win32, config=Release, delphi=23.0

## FixInsight
- Findings: 0

## Pascal Analyzer
- Totals: warnings=880, strong_warnings=53, optimizations=61, total=994
- Top warning sections:
  - Local variables that are referenced before they are set: 294
  - Functions called as procedures: 185
  - Variables that are referenced, but never set: 136
  - Mixing interface variables and objects: 52
  - Mismatch parameter value (32/64-bits): 39
  - Variables that are set, but never referenced: 35
  - Set before passed as out parameter: 35
  - Possible bad assignment: 27
  - Recursive subprograms: 21
  - For-loop variables not used in loop: 19
