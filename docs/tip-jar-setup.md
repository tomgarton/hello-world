# Setting up the tip jar in App Store Connect

Written 20 December 2026, from memory of App Store Connect rather than checked against it today. Apple moves and renames these screens, so a label may differ slightly. All of this is Tom's to do: it involves signing agreements and entering bank and tax details.

The tip jar is already in the app and stays hidden until these four products load from the App Store.

## 1. The Paid Apps agreement

In App Store Connect, open **Business** (it used to be called Agreements, Tax, and Banking).

1. Accept the **Paid Apps** agreement. Only the Account Holder can.
2. Add a bank account.
3. Fill in the tax forms it asks for.

The agreement shows as **Active** once Apple has processed them. That can take a day or two. In-app purchases don't load in any build until it is active.

## 2. The four tips

Open the app, then **Monetization > In-App Purchases**, and add four. For each one:

- **Type:** Consumable
- **Reference name:** only you see this
- **Product ID:** must match exactly. It can't be changed later, or reused if deleted.

| Reference name | Product ID | Display name | Price in the pictures |
|---|---|---|---|
| Tip small | `com.tomgarton.puggle.tip.small` | Tip: a coffee | $1.99 |
| Tip medium | `com.tomgarton.puggle.tip.medium` | Tip: a slice of cake | $4.99 |
| Tip large | `com.tomgarton.puggle.tip.large` | Tip: a takeaway dinner | $9.99 |
| Tip huge | `com.tomgarton.puggle.tip.huge` | Tip: a babysitter | $19.99 |

Then, inside each product:

1. **Availability:** all countries where the app is sold.
2. **Price:** choose a base country and a price. Apple works out the other countries. The prices above are placeholders, not a decision. The app shows whatever price you set here.
3. **App Store localization** (English): the display name from the table, and a description. Suggested description for all four: "A one-off tip. Opens extra app icons as a thank-you." Both fields have short length limits.
4. **Review information:** a screenshot of the tip jar page (`docs/previews/tips/price-pills-chosen.jpg` shows the page, though with the sample family's banner; a cleaner one can be made), and a note. Suggested note: "An optional tip found in Settings > Tip jar. It is paid once. As a thank-you, any tip opens extra app icons on the same page, and the largest tip opens one more. No feature of the app depends on it."

The display name and description appear on Apple's purchase sheet and in purchase history. The names in the app's own list come from the app.

When all of that is filled in, each product's status reads **Ready to Submit**.

## 3. Trying it before release

Once the agreement is active and the products are Ready to Submit, a TestFlight build should show the Tip jar row under Help in Settings. Purchases made in a TestFlight build are not charged.

To check: the row appears, the four prices match, a tip goes through and the thank-you shows, and cancelling the sheet does nothing.

## 4. Sending them to review

The first in-app purchases have to be reviewed together with a version of the app. On the app version's page, in the **In-App Purchases** section, select all four before submitting the version.

## 5. Small Business Program

Separate from the above, and worth doing: enrolling at developer.apple.com/app-store/small-business-program drops Apple's commission from 30% to 15%. It is a short form for the Account Holder.

## Not needed

- A Restore Purchases button, as far as I know. The app reads tips back from Apple's purchase history by itself (iOS 18 and later), so the icons return on a new phone without one. If App Review asks for a button, it is a small addition.
- Any change to the app. The ids above are already in `app/Puggle/Features/Family/TipJar.swift`.
