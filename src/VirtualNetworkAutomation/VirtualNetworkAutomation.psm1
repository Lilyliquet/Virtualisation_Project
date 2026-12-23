$public = @(Get-ChildItem -Path (Join-Path $PSScriptRoot 'Public') -Filter '*.ps1' -ErrorAction SilentlyContinue)

foreach ($file in $public) {
    try {
        . $file.FullName
    }
    catch {
        throw "Failed to dot-source $($file.FullName): $_"
    }
}

Export-ModuleMember -Function $public.BaseName
