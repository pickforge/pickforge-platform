# @pickforge/auth

UI-free Supabase Auth wrapper and entitlement reader for Pickforge apps.

## Usage

```ts
import { createPickforgeAuthClient } from "@pickforge/auth";

const auth = createPickforgeAuthClient({
  supabaseUrl,
  supabaseAnonKey,
  redirectUri: "pickforge://auth/callback",
  storage,
  openExternalUrl,
});

await auth.startOAuth("github");
```

## Scope

- Handles PKCE OAuth redirects and reads user entitlements from Supabase.
- Billing server helpers live in `@pickforge/billing`.
- App UI, team features, and offline behavior remain in each app repo.
