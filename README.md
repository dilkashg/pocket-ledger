# Pocket Ledger

A personal finance web app for tracking expenses, income and transfers across bank accounts and credit cards. It runs in the browser, can be added to an iPhone Home Screen, and works without an account. Signing in is optional and only adds cloud backup and sync.

- **Live site:** https://dilkashg.github.io/pocket-ledger/
- **Repository:** this repo (public). It holds only the app code. **No transactions or passwords are ever stored here.**

## How it is put together

```
Browser / iPhone Home Screen
   |  index.html (the whole app, plain HTML + CSS + JavaScript, no build step)
   |  config.js  (Supabase project URL + public "anon" key)
   |
   |-- Guest: data saved in the browser only (localStorage)
   |
   '-- Signed in + approved: the same data is also synced to Supabase
          Auth      -> logins and passwords (hashed, managed by Supabase)
          profiles  -> who is pending / approved / declined, and who is the admin
          ledger    -> one row per person holding that person's whole ledger as JSON
```

| Piece | What it does | Cost |
|---|---|---|
| GitHub Pages | Hosts `index.html` at the live address | Free (public repo) |
| Supabase | Login, approvals and cloud storage of each person's ledger | Free tier |

## Files in this repository

Upload **all five** files to the repository root. The app only needs the first two; the rest are the setup record, so you can rebuild the project later.

| File | Needed by the live site? | What it is |
|---|---|---|
| `index.html` | **Yes** | The entire app: screens, styling, sync, sign-in, approvals. |
| `config.js` | **Yes** | Your Supabase project URL and the public **anon** key. Safe to be public. **Never put the `service_role` / secret key here.** |
| `supabase.sql` | No (setup record) | Creates the `ledger` table. Run first. |
| `supabase-approval.sql` | No (setup record) | Adds the approval system (`profiles` table, pending/approved/declined, stricter access rules). Run second. |
| `README.md` | No | This file. |

When the app changes, usually only `index.html` needs re-uploading (GitHub: Add file -> Upload files -> commit; it replaces the old one). Wait about a minute, then hard-refresh.

## Setting it up from scratch

### 1. Supabase (database and logins)
1. Create a free project at https://supabase.com (personal email; region near you, e.g. Canada Central).
2. **SQL Editor -> New query**: paste `supabase.sql`, Run. Then new query: paste `supabase-approval.sql`, Run. (A "destructive operations" warning is expected: it only replaces access rules, no data is deleted.)
3. **Authentication -> Users -> Add user -> Create new user**: your own email and password, tick **Auto Confirm User**. This must be created **before** step 2's approval query is run if you want it made admin automatically (the oldest account becomes admin). If you create it afterwards, set `is_admin = true` and `status = approved` for it in **Table Editor -> profiles**.
4. **Authentication -> Sign In / Providers -> Email**: keep **Allow new users to sign up** ON and **Confirm email** ON.
5. **Authentication -> URL Configuration**: set **Site URL** to the live address and add the same address under **Redirect URLs**. Confirmation and password-reset emails send people back there.
6. **Project Settings -> API Keys**: copy the **Project URL** and the **anon / public** key (starts with `eyJ`). Put them in `config.js`. Never use the secret / `service_role` key.

### 2. GitHub Pages (hosting)
1. New **public** repository on your personal GitHub account.
2. Add file -> Upload files: drag in the five files (the files, not the folder). Commit.
3. **Settings** (tab row at the top of the repo) -> **Pages** (left sidebar) -> Source: **Deploy from a branch**, Branch: `main`, folder `/ (root)`, Save.
4. After a minute the site is live at `https://<username>.github.io/<repo>/`.

### 3. On each device
Open the live address in Safari. Optional: More -> Cloud sync -> sign in. To install: Share -> **Add to Home Screen**.

## Using it

**Where things are (More tab):** the More tab is a small menu with two pages.
- **Accounts & categories:** account names, types, currencies and opening balances; one shared list of categories and subcategories.
- **Sync, import & backup:** sign in / create account, access requests (admin), import (CIBC PDF or CSV), backup and restore.

**Categories:** there is one list. A category can be used for an expense, income or a refund (for example Shopping holds both a purchase and its refund). When adding an entry, income-style categories (Salary, Interest & Dividends, Refunds, Gifts Received, Miscellaneous) are shown first for Income and last for Expense. Older backups with separate expense/income lists are merged automatically when loaded.

**Guests (no account):** everything works; entries are saved only in that browser. Browsers can clear this storage (Safari may after about a week without use unless the app is on the Home Screen), so use **More -> Backup & restore** or sign in.

**Signed-in people:** entries are saved on the device first, then synced to the cloud a moment later. Offline changes sync when the connection returns. The same login on another device shows the same data.

**Approving new people (admin only):**
1. Someone taps More -> Cloud sync -> Create account, confirms their email, and signs in. They see "Waiting for approval" and can use the app locally meanwhile.
2. You see a banner on Home ("1 person is waiting for your approval") and a list under **More -> Access requests**.
3. Approve or Decline there. You can also Remove or restore people later.
There is no email or push notification; you check in the app.

**Importing a CIBC credit card statement (PDF):** More -> Import transactions -> choose the statement PDF. The app reads it on your device (the PDF is never uploaded; the PDF reader library loads from a CDN the first time), then shows a preview:
- It checks the parsed total against the statement's own total and says if they match.
- It picks the account from the card's last four digits (it remembers your choice), and offers to record the card payment as a transfer from a bank account.
- It guesses categories in this order: your own saved choices, your past entries, built-in merchant keywords, then CIBC's spend category. Rows it is unsure about are marked **Check**. Change a category and every row from the same merchant changes too, and the app remembers it for next time (stored in your ledger as `rules`).
- Re-importing the same statement is safe: entries already in the app are skipped.
- Only CIBC **credit card** statements are supported so far. Chequing/savings statements need their own reader (add one once a sample PDF layout is available).

**Importing a bank CSV download (any bank, with or without a header row):** More -> Sync, import & backup -> choose the CSV.
- The app works out the columns from the data (date, description, money out, money in or one signed amount, card number) and shows what it found with a sample value under each. Correct any column with its dropdown; the layout is remembered (`csvMaps` in your ledger).
- The account comes from the card number when there is one; otherwise it guesses (an interest-only file goes to Savings, otherwise Chequing). Check the **Add to account** box.
- Money moving between your own accounts is detected and saved as a **transfer**, not as spending or income: card payments, "internet transfer to/from account", and payments to a payee whose name contains another of your account names (for example a payee called "... ICICI"). Any row can be switched to or from a transfer in its dropdown, and the app remembers it per payee.
- The same transfer appearing in two files (the card file and the chequing file) is saved once.
- Duplicates are matched by account, amount, merchant and a date within 5 days, so a PDF import (purchase dates) and a CSV import (posting dates) of the same purchases do not double up.
- Categories are guessed the same way as for PDFs; bank wording is recognised (salary deposits, service charges and rebates, interest, ATM withdrawals).
- If the first row is a header with the words `date` and `amount`, the original importer is used (columns `date, type, amount, category, subcategory, account, to_account, description`).

**Moving data between copies of the app:** More -> Backup & restore -> Create backup -> Copy; on the other copy paste into Restore.

## How sync and safety work
- The whole ledger is one JSON document per person in `ledger`, with a revision counter. If two devices changed things independently, the app stops and asks which copy to keep; it never overwrites silently.
- Before loading cloud data over local data, it keeps a safety copy in the browser (`pocket-ledger-v1-before-cloud`).
- A different person signing in on the same device never inherits the previous person's entries.
- Signing out of an approved account syncs first, then removes that device's copy (the data stays in the cloud). It refuses if changes are not synced yet.
- The database itself only lets **approved** users read or write **their own** row. The admin can see the approvals list in the app but not other people's ledgers in the app.
- As the Supabase project owner you can read every row in the Supabase dashboard. Tell anyone you invite.

## Known limits and notes
- Supabase's built-in email sender allows only a few emails per hour; fine for a couple of people.
- Because sign-ups are open, strangers could create **pending** accounts. They can access nothing; decline them in the app or delete them in Supabase (Authentication -> Users).
- Free Supabase projects pause after about a week of no activity (data is kept; click Restore in the dashboard). Normal use prevents this.
- The first load needs internet (the Supabase library loads from a CDN). Not yet a full offline app (no service worker) and no custom Home Screen icon.
- Investments tracking is not built yet (planned for later). Everything is stored as CAD/other currencies per account.

## Troubleshooting
- **Old version still showing:** wait a minute after upload, then hard-refresh or use a private window.
- **"Wrong email or password":** reset it under More -> Cloud sync -> Forgot password?, or in Supabase -> Authentication -> Users.
- **"Waiting for approval" for your own account:** in Supabase Table Editor -> `profiles`, set your row to `status = approved` and `is_admin = true`.
- **Reset email link says expired:** request a new one and open it on the same device.
- **Sync problem banner:** More -> Cloud sync -> Sync now; check your connection.
