# Renewal-impact model

Microsoft raised Microsoft 365 suite prices on 1 July 2026. Existing customers keep their current price until their next renewal, so the increase arrives renewal by renewal. The model works out, for each subscription, what you pay now and what you will pay next.

## Inputs

| Input | Where it comes from |
|---|---|
| Seats (`totalLicenses`) and renewal date (`nextLifecycleDateTime`) | Graph `/v1.0/directory/subscriptions` |
| Old and new list price | `PriceList` (`PriceBeforeJul2026`, `PriceFromJul2026`) |
| Term length, discount, billing frequency, actual price paid | `Contracts` (optional, defaults: 12 months, 0%, annual) |
| Assigned and inactive seats | Graph `/subscribedSkus` and `/users` with `signInActivity` |

## Calculation

```
TermStart        = RenewalDate − TermMonths
CurrentUnitPrice = Contracts.CurrentUnitPricePaid
                   else PriceBeforeJul2026 if TermStart < 1 July 2026
                   else PriceFromJul2026
NewUnitPrice     = PriceFromJul2026 × (1 − Discount%) × (1.05 if billed monthly on an annual term)

AnnualCostNow       = Seats × CurrentUnitPrice × 12
AnnualCostAtRenewal = Seats × NewUnitPrice × 12
RenewalImpact       = AnnualCostAtRenewal − AnnualCostNow

Right-sized cost    = (Assigned − Inactive) × NewUnitPrice × 12      (Power BI, per SKU)
Potential saving    = Purchased × NewUnitPrice × 12 − Right-sized cost
```

## Example

300 × Microsoft 365 E3 bought on a 12-month term starting March 2026, renewing March 2027:

- Today: 300 × $36 × 12 = **$129,600**
- At renewal: 300 × $39 × 12 = **$140,400** (+$10,800)
- 40 inactive and 15 unassigned seats, right-sized to 245: 245 × $39 × 12 = **$114,660**
- Right-sizing more than cancels the increase: **$25,740 less than renewing as-is.**

## Limits

- Microsoft phases some increases above 10% over several years. The model applies the full new price at the next renewal, so it shows the worst case.
- Multi-year (36-month) NCE terms lock the price for the whole term. Set `TermMonths = 36` in Contracts.
- Assigned and inactive seats are counted per SKU. If one SKU has several subscriptions, the dashboard shows waste at SKU level.
- List prices are USD. Enter your currency's prices, or your partner's prices, in PriceList.
