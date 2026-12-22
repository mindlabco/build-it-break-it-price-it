<#
.SYNOPSIS
  Creates the SharePoint lists for the M365 Licence Command Centre and loads the
  price list and negotiation checklist template.

.DESCRIPTION
  Run once against an existing SharePoint site (a team or communication site).
  Requires PnP.PowerShell 2.x and an Entra app registration for PnP
  (Register-PnPEntraIDAppForInteractiveLogin) because the old PnP multi-tenant app was retired.

.EXAMPLE
  ./Deploy-LicenceCommandCentre.ps1 -SiteUrl https://contoso.sharepoint.com/sites/LicenceCommandCentre -PnPClientId 00000000-0000-0000-0000-000000000000
#>
param(
    [Parameter(Mandatory)] [string] $SiteUrl,
    [Parameter(Mandatory)] [string] $PnPClientId,
    [string] $DataFolder = (Join-Path $PSScriptRoot '..' 'data')
)

$ErrorActionPreference = 'Stop'
Connect-PnPOnline -Url $SiteUrl -Interactive -ClientId $PnPClientId

function New-LccList {
    param([string] $Name, [string] $Description)
    if (-not (Get-PnPList -Identity $Name -ErrorAction SilentlyContinue)) {
        New-PnPList -Title $Name -Template GenericList -OnQuickLaunch | Out-Null
        Set-PnPList -Identity $Name -Description $Description | Out-Null
        Write-Host "Created list $Name"
    } else { Write-Host "List $Name already exists" }
}

function Add-LccField {
    # Internal names have no spaces so Power BI and Power Automate see the same names.
    param([string] $List, [string] $Name, [string] $Type, [string[]] $Choices)
    if (Get-PnPField -List $List -Identity $Name -ErrorAction SilentlyContinue) { return }
    switch ($Type) {
        'Choice' { Add-PnPField -List $List -InternalName $Name -DisplayName $Name -Type Choice -Choices $Choices -AddToDefaultView | Out-Null }
        default  { Add-PnPField -List $List -InternalName $Name -DisplayName $Name -Type $Type -AddToDefaultView | Out-Null }
    }
}

# 1. Price list (one row per SKU part number)
New-LccList 'PriceList' 'List prices per SKU before and after the July 2026 Microsoft 365 price update. Edit to match what you pay.'
foreach ($f in @(
    @{N='SkuPartNumber';T='Text'}, @{N='Category';T='Text'},
    @{N='PriceBeforeJul2026';T='Number'}, @{N='PriceFromJul2026';T='Number'},
    @{N='Unit';T='Text'}, @{N='VerifyPartNumber';T='Text'}, @{N='Notes';T='Note'})) {
    Add-LccField 'PriceList' $f.N $f.T
}

# 2. Contracts (your agreement terms, typed once per contract)
New-LccList 'Contracts' 'Agreement terms per SKU: partner, term, billing, negotiated discount, owner.'
foreach ($f in @(
    @{N='SkuPartNumber';T='Text'},
    @{N='Agreement';T='Choice';C=@('CSP NCE','Enterprise Agreement','MCA-E','Direct (web)','Other')},
    @{N='Partner';T='Text'}, @{N='TermMonths';T='Number'},
    @{N='BillingFrequency';T='Choice';C=@('Annual','Monthly','Triennial')},
    @{N='NegotiatedDiscountPct';T='Number'}, @{N='CurrentUnitPricePaid';T='Number'},
    @{N='NoticeDays';T='Number'}, @{N='OwnerEmail';T='Text'}, @{N='Notes';T='Note'})) {
    Add-LccField 'Contracts' $f.N $f.T $f.C
}

# 3. Licence subscriptions (written nightly by flow 01 - one row per commerce subscription)
New-LccList 'LicenceSubscriptions' 'Written nightly from Microsoft Graph /directory/subscriptions. Do not edit by hand.'
foreach ($f in @(
    @{N='SubscriptionId';T='Text'}, @{N='SkuId';T='Text'}, @{N='SkuPartNumber';T='Text'},
    @{N='Category';T='Text'}, @{N='Status';T='Text'}, @{N='IsTrial';T='Boolean'},
    @{N='TotalLicences';T='Number'}, @{N='NextLifecycleDate';T='DateTime'},
    @{N='DaysToRenewal';T='Number'}, @{N='CurrentUnitPrice';T='Number'}, @{N='NewUnitPrice';T='Number'},
    @{N='AnnualCostNow';T='Number'}, @{N='AnnualCostAtRenewal';T='Number'}, @{N='RenewalImpact';T='Number'},
    @{N='PriceMissing';T='Boolean'}, @{N='ReadinessScore';T='Number'}, @{N='OwnerEmail';T='Text'},
    @{N='LastAlertDays';T='Number'}, @{N='LastSynced';T='DateTime'})) {
    Add-LccField 'LicenceSubscriptions' $f.N $f.T
}

# 4. Licence SKUs (written nightly by flow 01 - one row per SKU, seat-level facts)
New-LccList 'LicenceSkus' 'Seat counts per SKU: purchased, assigned, inactive. Written nightly by flow 01.'
foreach ($f in @(
    @{N='SkuId';T='Text'}, @{N='SkuPartNumber';T='Text'}, @{N='Category';T='Text'},
    @{N='EnabledUnits';T='Number'}, @{N='AssignedUnits';T='Number'}, @{N='UnassignedUnits';T='Number'},
    @{N='InactiveAssigned';T='Number'}, @{N='DisabledAssigned';T='Number'},
    @{N='CopilotActiveUsers';T='Number'}, @{N='CopilotAlertUnused';T='Number'}, @{N='NewUnitPrice';T='Number'},
    @{N='AnnualWaste';T='Number'}, @{N='LastSynced';T='DateTime'})) {
    Add-LccField 'LicenceSkus' $f.N $f.T
}

# 5. Negotiation checklist template (the 16 steps; edit to suit)
New-LccList 'NegotiationChecklistTemplate' 'Steps copied into NegotiationTasks for every renewal inside 180 days.'
foreach ($f in @(
    @{N='StepOrder';T='Number'}, @{N='Phase';T='Text'}, @{N='DueDaysBeforeRenewal';T='Number'},
    @{N='Weight';T='Number'}, @{N='Guidance';T='Note'})) {
    Add-LccField 'NegotiationChecklistTemplate' $f.N $f.T
}

# 6. Negotiation tasks (one row per step per renewal; owners tick these off)
New-LccList 'NegotiationTasks' 'Checklist items per renewal. Mark Status = Done as you go; the readiness score updates nightly.'
foreach ($f in @(
    @{N='SubscriptionId';T='Text'}, @{N='SkuPartNumber';T='Text'}, @{N='RenewalDate';T='DateTime'},
    @{N='StepOrder';T='Number'}, @{N='Phase';T='Text'}, @{N='DueDate';T='DateTime'},
    @{N='Weight';T='Number'}, @{N='TaskStatus';T='Choice';C=@('Not started','In progress','Done','Not applicable')},
    @{N='OwnerEmail';T='Text'}, @{N='Guidance';T='Note'}, @{N='Evidence';T='Note'})) {
    Add-LccField 'NegotiationTasks' $f.N $f.T $f.C
}

# 7. Renewal history (daily snapshot for trend lines)
New-LccList 'RenewalHistory' 'Daily snapshot of seats and cost per SKU, for trends in Power BI.'
foreach ($f in @(
    @{N='SnapshotDate';T='DateTime'}, @{N='SkuPartNumber';T='Text'},
    @{N='EnabledUnits';T='Number'}, @{N='AssignedUnits';T='Number'},
    @{N='InactiveAssigned';T='Number'}, @{N='AnnualWaste';T='Number'})) {
    Add-LccField 'RenewalHistory' $f.N $f.T
}

# Load seed data
function Import-LccCsv {
    param([string] $List, [string] $File)
    $path = Join-Path $DataFolder $File
    if (-not (Test-Path $path)) { return }
    if ((Get-PnPListItem -List $List -PageSize 1).Count -gt 0) { Write-Host "$List already has items - skipped"; return }
    foreach ($row in Import-Csv $path) {
        $values = @{}
        $row.PSObject.Properties | ForEach-Object { if ($_.Value -ne '') { $values[$_.Name] = $_.Value } }
        Add-PnPListItem -List $List -Values $values | Out-Null
    }
    Write-Host "Loaded $File into $List"
}
Import-LccCsv 'PriceList' 'PriceList.csv'
Import-LccCsv 'NegotiationChecklistTemplate' 'NegotiationChecklistTemplate.csv'

Write-Host "`nDone. Next: run ../entra/New-LccAppRegistration.ps1, then import the flows." -ForegroundColor Green
