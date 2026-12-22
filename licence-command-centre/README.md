# M365 Licence Command Centre

**Is your Copilot being used, what does the rest cost, and what should you do before you renew?**

A free Power Platform solution that checks every night, live from Microsoft Graph, how many of your Copilot licences are in use and what the unused ones cost. It does the same for Microsoft 365 and Power Platform. It shows the cost of each renewal at the July 2026 prices, alerts owners before each renewal date, and walks them through a negotiation checklist with a readiness score.

Built for the YouTube channel **Build It. Break It. Price It.** by Paras Dodhia.

> **Status: preview (22 December 2026).** The SharePoint lists and all three flows have now run in a live tenant: the nightly sync, the Teams cards and emails, the 16-step checklist and the weekly digest all worked. It was a small tenant, so try it in a dev or sandbox tenant first. All seven Power BI pages, the Copilot alert and the short Monday email work with live data too.

## What's in the box

| Folder | What it is |
|---|---|
| `sharepoint/` | One PowerShell script that creates the 7 SharePoint lists and loads the price list and checklist |
| `entra/` | One PowerShell script that creates the read-only app registration for Microsoft Graph |
| `power-automate/flows/` | Three cloud flows: nightly Graph sync, daily renewal watch, weekly digest |
| `power-automate/cards/` | The Teams Adaptive Card the renewal watch posts |
| `power-bi/` | Power BI project (PBIP): semantic model, 32 DAX measures and seven report pages |
| `data/` | July 2026 price list, 16-step negotiation checklist, contracts example |
| `solution/` | The three flows as one importable Power Platform solution |
| `docs/` | Build guide and how the renewal-impact model works |

## What it does that others don't

1. **Renewal dates come live from Graph.** `GET /v1.0/directory/subscriptions` returns `nextLifecycleDateTime` for every subscription. Nobody types dates into a list.
2. **One package.** SharePoint lists, Power Automate and Power BI, all in this repo.
3. **Renewal-impact model.** Every subscription gets today's cost, the cost at renewal at July 2026 list prices (less your discount, plus 5% if you pay monthly), and the difference.
4. **Negotiation readiness built into the workflow.** Every renewal inside 180 days gets a 16-step checklist. Owners tick off steps and a weighted readiness score feeds the alerts. Under 60% inside 60 days, the flow escalates.
5. **Copilot comes first.** The first card in the report says how many Copilot licences are in use, out of the ones you own, and what the unused ones cost a year. You get one alert when the unused number goes up, not one every day. Power Apps, Power Automate and Power BI costs sit next to it.
6. **Easy to act on.** The report opens on a Start here page with one thing to do first. The Monday email leads with the same line.

## Quick start

1. Create a SharePoint site, then run `sharepoint/Deploy-LicenceCommandCentre.ps1`.
2. Run `entra/New-LccAppRegistration.ps1` and store the secret in Azure Key Vault.
3. Import the zip in `solution/` and fill in the eight settings it asks for (see `docs/build-guide.md`).
4. Run flow 01 once, then open `power-bi/LicenceCommandCentre.pbip` in Power BI Desktop and set the `SiteUrl` parameter.
5. Fill in the `Contracts` list: owner, discount, billing frequency. Everything else fills itself.

## Licences you need

- **Power Automate Premium** for the flow owner, because the HTTP action is a premium connector.
- **Entra ID P1** (or any suite that includes it), so Graph returns sign-in activity for inactive users.
- **Power BI Pro** to publish and share the report.

## Prices

`data/PriceList.csv` holds USD list prices per user per month on annual billing, from Microsoft's July 2026 pricing announcement. Rows marked `VerifyPartNumber = Yes` have a SKU part number I could not confirm. The flow flags any subscription it can't price (`PriceMissing`). You still get its renewal alerts, marked "Price missing", but no checklist until you add a price. For free products, add a row with `Category` set to `Free` and they are left out of alerts and the digest. List prices are not what you pay: put your real price or discount in the `Contracts` list.

## Keep your data private

The repo holds no tenant data: the lists, prices and contracts here are examples. Your real data stays in your SharePoint site and your Power BI workspace.

- Never commit a `.pbix` file or the PBIP `cache.abf`. They contain your data. The `.gitignore` blocks both.
- Never use **Publish to web** for this report. It makes the report public on the internet.
- Share the report as a **Power BI app** to a security group, with Build permission and export turned off.
- Keep the SharePoint site private. Viewers only need access to the app.
- Screenshots or demos: use a dev tenant with made-up users. The lists store counts per SKU, not user names, but owner emails appear in Contracts and NegotiationTasks.

## What changed (version 1.0.1.0, 22 December 2026)

- **Start here page:** four plain answers, with Copilot at the top and one thing to do first.
- **Copilot alert:** a Teams card and an email when unused Copilot licences go up. It stays quiet when nothing changed or when Microsoft's usage report can't be read.
- **Shorter Monday email:** the subject line is the one thing to do this week.
- **Copilot Studio packs:** counted as packs, so they no longer look like unused seats.
- **Already installed?** Add a Number column called `CopilotAlertUnused` to the LicenceSkus list before you import this version.

## What changed (version 1.0.0.3, 22 December 2026, after the first live test)

- **Importable solution:** no need to build the flows by hand.
- **App secret:** read from Azure Key Vault through Dataverse. Flows can't use a secret environment variable directly.
- **Copilot usage:** Graph rejected `$format=application/json` for this report and sent a download link for a CSV file instead. The flow now follows the link and reads the CSV. If the report can't be read, Copilot usage stays blank instead of showing a false 0.
- **Copilot Business:** its real part number is `MICROSOFT_365_COPILOT_FOR_BUSINESS`. It is now priced and counted.
- **Price list:** added Business Premium (no Teams), Teams Enterprise and 12 free or trial products.
- **Monthly billing:** the 5% uplift is now applied. It was being missed.
- **Power BI:** free and expired products no longer clutter the charts, and unassigned Copilot seats count as idle cost.
- **Cancelled subscriptions:** ignored once the nightly sync hasn't seen them for 3 days.

## What changed (21 December 2026)

- **Power BI:** all six report pages now have their visuals. They were empty before.
- **Copilot usage:** moved from the beta Graph endpoint to version 1.0. Only people active in the last 30 days count as active.
- **Checklist:** each renewal gets its own 16 steps. Before, a subscription that kept its ID would have reused last year's finished checklist.
- **Missing prices:** subscriptions with no price now get alerts instead of being skipped.
- **Nightly sync:** handles subscriptions that have no renewal date.

If you built the flows by hand, turn yours off and import the solution instead.

## Credits

Tony Redmond's free [Microsoft 365 Licensing Report](https://office365itpros.com/2024/02/14/microsoft-365-licensing-report/) PowerShell script pioneered per-user licence cost reporting. This project builds on the same Graph data and turns it into a scheduled Power Platform solution with renewals and negotiation.

## Disclaimer

Not affiliated with Microsoft. This isn't licensing, legal or financial advice. Check prices and terms with your Microsoft partner before you act.

## Licence

MIT, same as the rest of this repo.
