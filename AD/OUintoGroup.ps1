Import-Module ActiveDirectory

# ==========================================
# CONFIGURATION - OU TO GROUP MAPPING
# ==========================================

$Mappings = @(
    @{
        OU = "OU=Site1,OU=Accounts,DC=domain,DC=ca"
        Groups = @(
            "Group-Site1-Users"
            "Group-Site1-Applications"
            "Group-Site1-VPN"
        )
    },
    @{
        OU = "OU=Site2,OU=Accounts,DC=domain,DC=ca"
        Groups = @(
            "Group-Site2-Users"
            "Group-Site2-Applications"
        )
    }
)

# ==========================================
# PROCESS MAPPINGS
# ==========================================

foreach ($Mapping in $Mappings) {

    $SearchBase = $Mapping.OU

    Write-Host "`n====================================" -ForegroundColor Cyan
    Write-Host "Processing OU: $SearchBase"
    Write-Host "====================================" -ForegroundColor Cyan

    try {
        # Get enabled users from OU
        $Users = @(Get-ADUser -Filter 'Enabled -eq $true' `
            -SearchBase $SearchBase `
            -SearchScope Subtree `
            -ErrorAction Stop)

        Write-Host "Enabled users found: $($Users.Count)" -ForegroundColor Green

        # Safety check
        if ($Users.Count -eq 0) {
            Write-Host "No enabled users found. Skipping OU." -ForegroundColor Red
            continue
        }

        # Process each associated group
        foreach ($GroupName in $Mapping.Groups) {

            Write-Host "`nProcessing Group: $GroupName" -ForegroundColor Cyan

            try {
                # Validate group
                $Group = Get-ADGroup -Identity $GroupName -ErrorAction Stop

                # Clear existing group membership
                $ExistingMembers = @(Get-ADGroupMember -Identity $Group)

                foreach ($Member in $ExistingMembers) {
                    Remove-ADGroupMember -Identity $Group `
                        -Members $Member `
                        -Confirm:$false `
                        -ErrorAction Stop
                }

                Write-Host "Removed $($ExistingMembers.Count) existing members." -ForegroundColor Yellow

                # Add enabled users
                $AddedCount = 0

                foreach ($User in $Users) {
                    try {
                        Add-ADGroupMember -Identity $Group `
                            -Members $User `
                            -ErrorAction Stop

                        Write-Host "Added: $($User.SamAccountName)" -ForegroundColor Green
                        $AddedCount++
                    }
                    catch {
                        Write-Host "Failed: $($User.SamAccountName) - $_" -ForegroundColor Red
                    }
                }

                Write-Host "Completed $GroupName - Added: $AddedCount" -ForegroundColor Green
            }
            catch {
                Write-Host "ERROR processing group $GroupName : $_" -ForegroundColor Red
                continue
            }
        }
    }
    catch {
        Write-Host "ERROR processing OU $SearchBase : $_" -ForegroundColor Red
        continue
    }
}

Write-Host "`nAll OU-to-group mappings processed." -ForegroundColor Cyan