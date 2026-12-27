# Site review fixes (Dec 27, 2026)

An outside review found five problems; this change fixed all five.

## Summary

1. **Resume degree:** now B.S. Computer Information Systems (`site/resume.html`).
2. **Speed:** pages are cached at Cloudflare's edge, so most visits skip the trip to Germany.
3. **Human page link preview:** shows the comp card photo (`site/images/og-human.jpg`).
4. **Home photos:** sharper, from the new comp card (`portrait.webp`, `comp-profile.webp`).
5. **Human page layout:** the lead photo fills the full height beside the stats on desktop.

## Caching

The footer showed 505 ms because every page went to Falkenstein; Cloudflare doesn't cache HTML by default.

- **Origin (`default.conf`):** pages, CSS and PDF send `public, max-age=0, must-revalidate, s-maxage=3600`; images, fonts and scripts send 7 days.
- **Edge (`cloudflare_ruleset.cache`):** caches the whole site and follows the origin's headers.
- **Purge (`purge-cache` CI job):** polls `/?deploy=<sha>` until the new build is live (up to 15 minutes), then empties the cache.
- **Gotcha:** a per-location `add_header` in nginx drops all server-level headers, so one `map` and one server-level `add_header` set `Cache-Control`.
- The footer number drops slowly, since it's UptimeRobot's rolling average.

## Other details

- Apps cache link previews, so an old share may keep the old image; LinkedIn's Post Inspector refreshes it.
- The hero needs about 1000 px of image to look sharp on a 3x phone; it was 300 px.
- `headshot.webp` and `model-street.jpg` were removed (still in Git history).
- On phones (640 px and under) the Human lead photo goes back to its natural shape.

## Follow-up step (Christian, if not done yet)

Turn on the purge: create a Cloudflare token with only *Zone → Cache Purge → Purge* for christian-wallace.com. Add it as repo secret `CLOUDFLARE_PURGE_TOKEN`, and the zone ID as repo variable `CLOUDFLARE_ZONE_ID`. Until then, pages refresh within an hour.

The cache rule apply needed *Zone → Cache Rules → Edit* on the Terraform token; that was added and the apply re-run.

## Rollback

`git revert` the merge commit; HCP Terraform removes the cache rule.
