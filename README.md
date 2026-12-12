# Pocket Ledger

A personal finance web app. One file (`index.html`), no build step. Your data is saved in the browser and synced to your own private Supabase account, so every device sees the same ledger.

Your transactions are never stored in this repository. Only the app code is public.

## One-time setup

### 1. Supabase (the database)
1. Create a free project at https://supabase.com (pick a region near you, e.g. Canada Central).
2. **SQL Editor -> New query**, paste the contents of `supabase.sql`, click **Run**.
3. **Authentication -> Users -> Add user -> Create new user**. Enter your email and a strong password, and tick **Auto Confirm User**.
4. **Authentication -> Sign In / Providers -> Email**: turn **off** "Allow new users to sign up" so nobody else can create an account.
5. **Project Settings -> API**: copy the **Project URL** and the **anon public** key.
   Never use the `service_role` key in this app.
6. Put those two values into `config.js`.

### 2. GitHub Pages (the hosting)
1. Create a public repository on your personal GitHub account, e.g. `pocket-ledger`.
2. Upload `index.html`, `config.js`, `README.md` and `supabase.sql` to the repository root.
3. **Settings -> Pages -> Build and deployment**: Source = "Deploy from a branch", Branch = `main`, folder = `/ (root)`. Save.
4. After a minute your app is live at `https://<your-username>.github.io/pocket-ledger/`.

### 3. On each device
Open the address in Safari, go to **More -> Cloud sync**, sign in, then Share -> **Add to Home Screen**.

## Moving your existing data
On the old copy of the app: More -> Backup & restore -> Create backup -> Copy.
On the new one: sign in, paste into Restore, tap Restore. It then syncs to the cloud automatically.

## How sync behaves
- Every change is saved on the device first, then pushed to the cloud a moment later.
- Offline changes are kept and pushed when you are back online.
- If two devices changed things independently, the app stops and asks which copy to keep. It never overwrites silently.
- Before it replaces local data with cloud data, it keeps a safety copy in the browser (`pocket-ledger-v1-before-cloud`).
- The cloud copy cannot be deleted from the app.
