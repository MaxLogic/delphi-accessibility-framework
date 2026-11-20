# Static analysis baseline: MaxLogicAccessibilityFramework.Tests

- Timestamp: 2026-11-20T16:01:37
- Baseline file: `F:\projects\MaxLogic\Accessibility-Framework\scripts\static-analysis-baseline.json`
- Summary: `F:\dev-artifacts\runs\Accessibility-Framework-main\orch-20261120-b\final-analysis\update\summary.md`
- Context: platform=Win32, config=Release, delphi=23.0

## FixInsight
- Findings: 0

## Pascal Analyzer
- Totals: warnings=891, strong_warnings=53, optimizations=63, total=1007
- Top warning sections:
  - Local variables that are referenced before they are set: 295
  - Functions called as procedures: 183
  - Variables that are referenced, but never set: 136
  - Mixing interface variables and objects: 52
  - Mismatch parameter value (32/64-bits): 39
  - Set before passed as out parameter: 35
  - Variables that are set, but never referenced: 32
  - Possible bad assignment: 30
  - Recursive subprograms: 21
  - For-loop variables not used in loop: 19
