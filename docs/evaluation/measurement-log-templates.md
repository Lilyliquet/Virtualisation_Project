# Measurement log templates

CSV column headers for the logs listed in [`results/README.md`](../../results/README.md) that
are not produced directly by a script. Create each file under `results/` with these headers
before the first run, and append one row per repetition — per the methodology (Section 3.9), at
least three repetitions for the manual build and at least five for the scripted build.

## `deployment-time-log.csv`

```
Run,BuildMethod,StartTime,EndTime,DurationMinutes,Notes
1,Manual,,,,
1,Scripted,,,,
```

## `configuration-errors-log.csv`

```
Run,BuildMethod,ChecklistItem,Result,ReworkRequired,Notes
1,Manual,1,Pass,No,
```

`ChecklistItem` refers to the row number in
[`docs/evaluation/design-checklist.md`](design-checklist.md).

## `compliance-log.csv`

```
Run,HardeningState,Host,Category,ControlsChecked,ControlsPassed,Notes
1,Before,DC01,Account and password policy,,,
1,After,DC01,Account and password policy,,,
```

`HardeningState` is `Before` or `After` per the methodology's H3 (Section 3.7); `Category`
matches a row of [`docs/evaluation/cis-control-subset.md`](cis-control-subset.md).

## `exposure-log.csv`

```
Run,HardeningState,ScanOrigin,TargetHost,OpenTcpPorts,OpenUdpPorts,Notes
1,Before,LAN,DC01,,,
1,Before,DMZ,WEB01,,,
```

## `recovery-log.csv`

```
Run,RecoveryMethod,Target,StartTime,EndTime,DurationMinutes,Notes
1,BackupRestore,DC01,,,,
1,ScriptedRebuild,DC01,,,,
```

All raw rows are published (never only summary statistics), per the reliability argument in the
methodology (Section 3.11).
