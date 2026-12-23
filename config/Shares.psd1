@{
    # File share definitions for FS01. Each principal must already exist as an AD group
    # (see config/Users.csv) before Set-FileShares is run.
    Shares = @(
        @{
            Name          = 'Finance$'
            Path          = 'D:\Shares\Finance'
            Description   = 'Finance department documents (hidden share)'
            FullAccess    = @('Administrators')
            ChangeAccess  = @('Finance-Staff')
            ReadAccess    = @('Management-Staff')
        }
        @{
            Name          = 'IT'
            Path          = 'D:\Shares\IT'
            Description   = 'IT department documents and runbooks'
            FullAccess    = @('Administrators')
            ChangeAccess  = @('IT-Staff')
            ReadAccess    = @()
        }
        @{
            Name          = 'Public'
            Path          = 'D:\Shares\Public'
            Description   = 'Company-wide announcements and templates'
            FullAccess    = @('Administrators')
            ChangeAccess  = @('IT-Staff')
            ReadAccess    = @('Finance-Staff', 'Sales-Staff', 'Management-Staff')
        }
    )
}
