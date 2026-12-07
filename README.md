# Wishlist

Shared Christmas and flat wishlist for Jack and Jakey, plus a private Gifts tab where Jack tracks the presents he's buying for Mum and Jakey. It's a single `index.html` on GitHub Pages, with the gym tracker's Supabase project behind it. It works the same way as House Hunt.

## Set up (once)

1. **Database:** in Supabase, open the SQL Editor, then run `supabase/schema.sql` followed by `supabase/seed.sql`.
2. **Members:** in the SQL Editor, run the "ADD THE TWO OF YOU" snippet at the bottom of `schema.sql`. The easiest version copies the two of you from `hh_members`.
3. **Edge Function:** go to Edge Functions › `link-preview`, paste in `supabase/functions/link-preview/index.ts` and deploy.
   - It's now members only, so JWT verification can be on or off.
   - Delete the `ALLOW_ANON_TEST` secret if you ever set it.
4. **App config:** `SUPABASE_URL` and `SUPABASE_KEY` at the top of `index.html` are already set to the gym tracker project (same values as House Hunt).
5. **Hosting:** create a GitHub repo called `wishlist`, push these files, then go to Settings › Pages and deploy from the `main` branch, root folder. The app will be at `https://<you>.github.io/wishlist/`.
6. **First run:** sign in, then press **Check prices** once. That fills in the pictures for everything except Argos.
7. **+ Wishlist button:** open the menu (your initial, top right) and choose **Get the + Wishlist button**. Drag the button onto your bookmarks bar. Use it on Argos pages to add the masher and rice cooker pictures.

## Updates that need SQL

Run each of these once in the SQL Editor, in order (each is safe to re-run):

- `supabase/migrations/2026-11-20-someones-getting-this.sql`: adds the "Someone's getting this" status.
- `supabase/migrations/2026-11-20-share-links.sql`: share links for family (`share.html`).
- `supabase/migrations/2026-11-20-sizes.sql`: a Size on each product link, shown in the app and on share pages.
- `supabase/migrations/2026-12-07-gifts.sql`: the private **Gifts** tab (presents for Mum and Jakey).

## How it fits together

| Piece | What it does |
|---|---|
| `wl_members` + `wl_is_member()` | Only the two of you get in. Every `wl_` table has a members-only rule. Other gym tracker accounts see nothing. |
| `wl_items` | One row per thing you want: Flat or Christmas, category, quantity, top pick, who bought it, and who's getting it for you ("Someone's getting this", name optional). |
| `wl_options` | One row per product link: picture, price, previous price, size (optional) and when it was last checked. `auto_fetch = false` for shops that block us (Argos). |
| `link-preview` function | Reads the picture, name and price from a link. Takes `{ url }` or `{ urls: [...] }` (up to 20, used by Check prices). |
| `bookmarklet.html` | Creates the + Wishlist button. It reads the product page in your own browser, then opens the app at `#add?url=…&title=…&image=…&price=…`. |
| `share.html` + `wl_shares` | Private link per person (e.g. Mum), made from **Share list**. No sign-in: the page can only call `wl_share_view`, `wl_share_claim` and `wl_share_unclaim` with its secret token (kept after the `#`, so it isn't sent to GitHub). It hides bought items and things someone else is getting. **Turn off** in the app stops a link straight away. |
| `wl_gift_people` + `wl_gifts` | The **Gifts** tab. Its rule is owner only, not members only: each row belongs to whoever made it, so Jakey can't see Jack's gifts, even through the database. Share links can't reach it. The tab only shows for the member whose name starts "Jack" (`GIFTS_OWNER` in `index.html`). Mum and Jakey are added automatically the first time. Each person has a budget, and each present goes Idea › Ordered › Arrived › Wrapped. Anything past Idea counts as spent. **Check prices** on this tab only refreshes ideas. **Wrap up** covers every tile in wrapping paper and hides the details panel and budget amounts, so nobody nearby can see. Press **Esc** to wrap everything instantly. It's remembered per device: wrapped by default on a laptop, unwrapped on a phone. |
| `sw.js` | Lets the app open offline, read-only. **Bump `VERSION` when you change `index.html`.** |

- **Sign-in:** same email and password as the gym tracker. The session is kept under `wl-auth`, so it doesn't clash with the gym tracker or House Hunt.
- **Live updates:** each of you sees the other's changes straight away, through Supabase Realtime on `wl_items` and `wl_options`.
- **Check prices:** refreshes every option with `auto_fetch = true`. A changed price keeps the old one as "was £x". A shop that starts blocking is switched to `auto_fetch = false` automatically.

## Testing the link fetcher

`tools/link-preview-test.html` calls the function with the anon key, which the function now refuses. To use it again, temporarily add the secret `ALLOW_ANON_TEST=true` (Edge Functions › Secrets), then remove it afterwards.
