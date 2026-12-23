# OU and group structure

Status: draft — provisioned by `New-BulkUsers.ps1` from [`config/Users.csv`](../../config/Users.csv).
All accounts are synthetic test data (no real names or personal data), per the ethical
considerations in the proposal.

## Organisational units

| OU | Purpose |
|---|---|
| `Staff` | General staff accounts (IT, Finance, Sales) |
| `Management` | Management accounts, held separately so stricter GPOs can be scoped to them later |
| `Groups` | Security groups (created by `New-BulkUsers.ps1`) |

## Security groups

| Group | Members | Used by |
|---|---|---|
| `IT-Staff` | IT department | `IT` share (change access) |
| `Finance-Staff` | Finance department | `Finance$` share (change access) |
| `Sales-Staff` | Sales department | `Public` share (read access) |
| `Management-Staff` | Management OU | `Finance$` and `Public` shares (read access) |

## Naming convention

- OU names: PascalCase, singular department/function name (`Staff`, `Management`).
- Group names: `<Department>-Staff` for department-wide security groups.
- SamAccountName: first initial + surname, lower case (e.g. `jsmith`), matching
  [`config/Users.csv`](../../config/Users.csv).

Update this file and `config/Users.csv` together whenever the design changes — `New-BulkUsers.ps1`
treats the CSV as the single source of truth and reconciles AD to match it on every run.
