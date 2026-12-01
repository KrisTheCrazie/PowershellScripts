
Import-Module ActiveDirectory

# Output report
$ReportPath = "C:\Reports\AD-Duplicate-ipPhone.csv"

# Retrieve all users with an ipPhone value
$Users = Get-ADUser -Filter * -Properties ipPhone, DisplayName, Enabled, DistinguishedName |
    Where-Object {
        -not [string]::IsNullOrWhiteSpace($_.ipPhone)
    }

# Identify duplicate ipPhone values
$Duplicates = $Users |
    Group-Object -Property ipPhone |
    Where-Object {
        $_.Count -gt 1
    }

# Build report
$Report = foreach ($Group in $Duplicates) {
    foreach ($User in $Group.Group) {

        # Extract OU from Distinguished Name
        $OU = ($User.DistinguishedName -split ',') |
            Where-Object { $_ -like 'OU=*' } |
            Select-Object -First 1

        [PSCustomObject]@{
            ipPhone       = $Group.Name
            DisplayName   = $User.DisplayName
            Username      = $User.SamAccountName
            Enabled       = $User.Enabled
            OU            = $OU -replace '^OU=', ''
            DistinguishedName = $User.DistinguishedName
            DuplicateCount = $Group.Count
        }
    }
}

# Export results
$Report |
    Sort-Object ipPhone, DisplayName |
    Export-Csv -Path $ReportPath -NoTypeInformation -Encoding UTF8

# Display results
$Report | Format-Table ipPhone, DisplayName, Username, Enabled, OU, DuplicateCount -AutoSize

Write-Host "`nReport saved to: $ReportPath" -ForegroundColor Green
