# Build guide

About 45–60 minutes the first time.

## 1. SharePoint (10 min)

1. Create a team site called **Licence Command Centre**. Keep it private: it holds cost data. In **Site settings › Regional settings**, set your own time zone, because the report shows dates in the site's time zone.
2. Install PnP.PowerShell 2.x and register a PnP app once: `Register-PnPEntraIDAppForInteractiveLogin`.
3. Run:
   ```powershell
   ./sharepoint/Deploy-LicenceCommandCentre.ps1 -SiteUrl https://<tenant>.sharepoint.com/sites/LicenceCommandCentre -PnPClientId <pnp-app-id>
   ```
4. Check that the lists exist: PriceList (44 rows), NegotiationChecklistTemplate (16 rows), Contracts, LicenceSubscriptions, LicenceSkus, NegotiationTasks and RenewalHistory.

## 2. Entra app registration (5 min)

```powershell
./entra/New-LccAppRegistration.ps1
```
Copy the tenant ID, client ID and secret. Put the secret in Azure Key Vault and never in the flow or in GitHub.

Key Vault setup:

1. Create a vault that uses **Azure role-based access control**.
2. Give yourself **Key Vault Secrets Officer** and give **Dataverse** (application ID `00000007-0000-0000-c000-000000000000`) **Key Vault Secrets User**, both on that vault only.
3. On the Azure subscription, open **Resource providers** and register **Microsoft.PowerPlatform**.
4. Add the app secret to the vault as `lcc-client-secret`.

## 3. Import the solution (10 min)

In Power Apps, go to **Solutions › Import solution** and pick the zip in `solution/`. Choose your SharePoint, Teams, Outlook and Dataverse connections, then fill in these settings:

| Schema name | Type | Value |
|---|---|---|
| lcc_SiteUrl | Text | Site URL from step 1 |
| lcc_TenantId | Text | Tenant ID |
| lcc_ClientId | Text | Client ID |
| lcc_ClientSecret | Secret (Azure Key Vault) | `/subscriptions/<id>/resourceGroups/<name>/providers/Microsoft.KeyVault/vaults/<name>/secrets/lcc-client-secret` |
| lcc_EscalationEmail | Text | Person who gets "at risk" emails |
| lcc_TeamsGroupId / lcc_TeamsChannelId | Text | Team and channel for the cards |
| lcc_DigestRecipients | Text | Emails for the Monday digest, separated by semicolons |

## 4. Turn on the flows (5 min)

The flows arrive switched off. Turn on flow 01 and run it once, check the lists, then turn on 02 and 03. In flow 01, the step **Get Copilot Usage** always shows as failed with "Found": Graph is answering with a download link, and the next step follows it.

The JSON files in `power-automate/flows/` are the same definitions, for reading or changing. After a change, run `python3 solution/build_solution.py` to rebuild the zip.

| Flow | Schedule | What it does |
|---|---|---|
| 01 Nightly Licence Sync | 02:00 daily | Graph: subscriptions, SKUs, inactive and disabled users, Copilot usage. Calculates prices and waste and upserts LicenceSkus and LicenceSubscriptions. Logs RenewalHistory. |
| 02 Renewal Watch | 07:00 daily | For renewals within 180 days: creates a checklist for this renewal, calculates readiness and, on entering the 180/90/60/30/7-day window, posts a Teams card and emails the owner. Escalates if readiness is below 60% inside 60 days. Also sends a Copilot alert when the number of unused Copilot licences goes up. Subscriptions with no price get alerts but no checklist. |
| 03 Weekly Renewal Digest | Monday 07:30 | One short email: the one thing to do first, Copilot use, the cost of unused seats, the next renewal, and any renewals in the next 180 days. |

Expressions worth explaining on camera:

- **Inactive seats per SKU without a loop.** Join every inactive user's `assignedLicenses` into one string, then `length(split(string, skuId)) - 1` counts how many hold that SKU.
- **Summing an array.** Power Automate has no `sum()`, so the flow uses `xpath(xml(json(...)), 'sum(/r/w)')`.
- **Copilot alert.** The flow stores the last unused count in `CopilotAlertUnused` and only speaks up when the new number is higher.
- **Alert windows.** The flow stores the window it last alerted in (`LastAlertDays`), so a missed run still alerts the next day and nobody gets duplicates.

## 5. Power BI (15 min)

1. Open `power-bi/LicenceCommandCentre.pbip` in Power BI Desktop. Turn on **File › Options › Preview features › Power BI Project (.pbip) save option** if asked.
2. Set the **SiteUrl** parameter and sign in to SharePoint with your organisational account.
3. No Windows PC? Copy `power-bi/` to a private Git repo and connect a Premium Per User or Fabric workspace to it under **Workspace settings › Git integration**.
4. Free products, expired subscriptions and subscriptions the sync no longer sees are left out of the report.
5. The model, 32 measures and seven report pages are ready. Check that each page loads, then publish and schedule a refresh at 04:00.

## 6. First run

1. Run flow 01 manually.
2. Filter LicenceSubscriptions on `PriceMissing = Yes` and add those SKUs to PriceList. For free products, set `Category` to `Free` so they don't trigger alerts.
3. Fill in Contracts for your main SKUs, with at least the owner and any negotiated discount.
4. Run flow 02 manually and check the Teams card. If you have unused Copilot licences, you also get the Copilot alert.
