<#
.SYNOPSIS
  Creates a read-only Entra app registration the flows use to call Microsoft Graph.

.DESCRIPTION
  Application permissions (all read-only):
    LicenseAssignment.Read.All  - /directory/subscriptions (renewal dates) and /subscribedSkus
    Organization.Read.All       - /subscribedSkus
    User.Read.All               - licence assignments per user
    AuditLog.Read.All           - signInActivity (needs Entra ID P1 or higher)
    Reports.Read.All            - Microsoft 365 and Copilot usage reports
  Admin consent is granted at the end (you must be a Privileged Role Administrator or Global Administrator).
  The client secret is printed once - put it straight into Azure Key Vault or the flow's
  secret environment variable. Never commit it to GitHub.
#>
param(
    [string] $DisplayName = 'M365 Licence Command Centre (read-only)',
    [int] $SecretMonths = 12
)
$ErrorActionPreference = 'Stop'
Connect-MgGraph -Scopes 'Application.ReadWrite.All','AppRoleAssignment.ReadWrite.All' -NoWelcome

$graphSp = Get-MgServicePrincipal -Filter "appId eq '00000003-0000-0000-c000-000000000000'"
$wanted  = 'LicenseAssignment.Read.All','Organization.Read.All','User.Read.All','AuditLog.Read.All','Reports.Read.All'
$roles   = $graphSp.AppRoles | Where-Object { $_.Value -in $wanted -and $_.AllowedMemberTypes -contains 'Application' }

$app = New-MgApplication -DisplayName $DisplayName -SignInAudience AzureADMyOrg -RequiredResourceAccess @(@{
    ResourceAppId  = $graphSp.AppId
    ResourceAccess = @($roles | ForEach-Object { @{ Id = $_.Id; Type = 'Role' } })
})
$sp = New-MgServicePrincipal -AppId $app.AppId

foreach ($r in $roles) {
    New-MgServicePrincipalAppRoleAssignment -ServicePrincipalId $sp.Id -PrincipalId $sp.Id -ResourceId $graphSp.Id -AppRoleId $r.Id | Out-Null
    Write-Host "Granted $($r.Value)"
}

$secret = Add-MgApplicationPassword -ApplicationId $app.Id -PasswordCredential @{
    DisplayName = 'licence-command-centre'
    EndDateTime = (Get-Date).AddMonths($SecretMonths)
}

$tenantId = (Get-MgContext).TenantId
Write-Host "`nTenant ID : $tenantId"
Write-Host "Client ID : $($app.AppId)"
Write-Host "Secret    : $($secret.SecretText)   (shown once - store it in Key Vault now)"
Write-Host "Secret expires: $($secret.EndDateTime). Diary a reminder - the flows stop when it expires." -ForegroundColor Yellow
