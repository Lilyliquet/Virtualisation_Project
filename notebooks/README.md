# Notebooks

Two Jupyter notebooks that make Stages 4-5 easy to run and measure. They wrap the PowerShell
module and scripts already in this repository (`src/`, `scripts/`) via `subprocess` calls to
`powershell.exe` - they do not reimplement any of the automation logic, and they do not run the
manual build for you (see [`docs/runbooks/manual-build-runbook.md`](../docs/runbooks/manual-build-runbook.md)
for that).

## Setup (once)

```powershell
pip install -r notebooks\requirements.txt
jupyter notebook
```

Open Jupyter **from the project's root folder** (the one containing `src`, `config`, `scripts`
and `results`) - both notebooks check for those folders on their first cell and stop with a clear
message if you start Jupyter from somewhere else.

## `01_Run_And_Measure.ipynb`

Stage 3 (optional stopwatch helper), Stage 4 (the scripted build, timed automatically) and Stage
5 (exposure scan, compliance logging, recovery timing). Run on a machine that can reach your lab
(ideally DC01 itself, or a management PC joined to the domain). Every PowerShell step runs in its
own process and prints both its normal output and its error stream, so a failed step is always
visible, never swallowed.

## `02_Analyze_Results.ipynb`

Reads every CSV under `results/` and produces descriptive statistics (mean, median, standard
deviation, range) and bar charts for deployment time, configuration errors, compliance and
exposure, saved as PNGs under `results/charts/`. Safe to run at any point, including with no data
yet - it reports which logs are empty rather than guessing or inventing numbers.

Run this after each repetition you log with the first notebook, or any time you want updated
charts for the report.
