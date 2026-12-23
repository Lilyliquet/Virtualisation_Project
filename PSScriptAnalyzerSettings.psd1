@{
    Severity    = @('Error', 'Warning')
    ExcludeRules = @(
        # Using plain-text passwords is unavoidable at the config-file boundary for a lab
        # project with no secrets vault; real credentials are never committed (see .gitignore).
        'PSAvoidUsingPlainTextForPassword'
        # Function names (New-BulkUsers, Set-FileShares, ...) are fixed by the project
        # proposal and methodology chapter; they are kept plural to match those documents.
        'PSUseSingularNouns'
    )
}
