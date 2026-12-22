# Build guide

About 60–90 minutes the first time.

## 1. SharePoint (10 min)

1. Create a team site called **Licence Command Centre**. Keep it private: it holds cost data.
2. Install PnP.PowerShell 2.x and register a PnP app once: `Register-PnPEntraIDAppForInteractiveLogin`.
3. Run:
   ```powershell
   ./sharepoint/Deploy-LicenceCommandCentre.ps1 -SiteUrl https://<tenant>.sharepoint.com/sites/LicenceCommandCentre -PnPClientId <pnp-app-id>
   ```
4. Check that the lists exist: PriceList (30 rows), NegotiationChecklistTemplate (16 rows), Contracts, LicenceSubscriptions, LicenceSkus, NegotiationTasks and RenewalHistory.

## 2. Entra app registration (5 min)

```powershell
./entra/New-LccAppRegistration.ps1
```
Copy the tenant ID, client ID and secret. Put the secret in Azure Key Vault and never in the flow or in GitHub.

## 3. Environment variables (5 min)

In a Power Platform solution called **Licence Command Centre**, create these environment variables:

| Schema name | Type | Value |
|---|---|---|
| lcc_SiteUrl | Text | Site URL from step 1 |
| lcc_TenantId | Text | Tenant ID |
| lcc_ClientId | Text | Client ID |
| lcc_ClientSecret | Secret (Azure Key Vault) | Key Vault secret reference |
| lcc_EscalationEmail | Text | Person who gets "at risk" emails |
| lcc_TeamsGroupId / lcc_TeamsChannelId | Text | Team and channel for the cards |
| lcc_DigestRecipients | Text | Emails for the Monday digest, separated by semicolons |

## 4. Flows (30–45 min)

The JSON files in `power-automate/flows/` are full workflow definitions. Every action, expression and connector call is in them. Build each flow in the solution action by action from the definition. That is also the on-camera part of the video. When all three work, export the solution and commit the zip to `solution/`.

| Flow | Schedule | What it does |
|---|---|---|
| 01 Nightly Licence Sync | 02:00 daily | Graph: subscriptions, SKUs, inactive and disabled users, Copilot usage. Calculates prices and waste and upserts LicenceSkus and LicenceSubscriptions. Logs RenewalHistory. |
| 02 Renewal Watch | 07:00 daily | For renewals within 180 days: creates a checklist for this renewal, calculates readiness and, on entering the 180/90/60/30/7-day window, posts a Teams card and emails the owner. Escalates if readiness is below 60% inside 60 days. Subscriptions with no price get alerts but no checklist. |
| 03 Weekly Renewal Digest | Monday 07:30 | One email with every renewal in the next 180 days, the total price increase and the total waste. |

Expressions worth explaining on camera:

- **Inactive seats per SKU without a loop.** Join every inactive user's `assignedLicenses` into one string, then `length(split(string, skuId)) - 1` counts how many hold that SKU.
- **Summing an array.** Power Automate has no `sum()`, so the flow uses `xpath(xml(json(...)), 'sum(/r/w)')`.
- **Alert windows.** The flow stores the window it last alerted in (`LastAlertDays`), so a missed run still alerts the next day and nobody gets duplicates.

## 5. Power BI (15 min)

1. Open `power-bi/LicenceCommandCentre.pbip` in Power BI Desktop. Turn on **File › Options › Preview features › Power BI Project (.pbip) save option** if asked.
2. Set the **SiteUrl** parameter and sign in to SharePoint with your organisational account.
3. The model, 26 measures and six report pages are ready. Check that each page loads, then publish and schedule a refresh at 04:00.

## 6. First run

1. Run flow 01 manually.
2. Filter LicenceSubscriptions on `PriceMissing = Yes` and add those SKUs to PriceList. For free products, set `Category` to `Free` so they don't trigger alerts.
3. Fill in Contracts for your main SKUs, with at least the owner and any negotiated discount.
4. Run flow 02 manually and check the Teams card.
