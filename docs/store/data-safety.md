# Google Play Data safety answers: Daymark

These answers match the code as of 18 Dec 2026 (version 1.2.0): no analytics, crash reporting or ad SDKs. Sign-in goes through the Stawi account service. Data is stored on the device (Drift) and on Stawi's own server (in Uganda while Daymark is being built; production will run in a Contabo data centre in Germany: update the privacy policy when it moves), with backups at Cloudflare in Western Europe. Optional location is captured at the moment of recording, in the foreground only: coordinates go to Stawi's own geolocation service, and town and country are stored with the entry on Stawi's server.

## Overview
| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | Yes |
| Is all of the user data collected by your app encrypted in transit? | Yes (HTTPS only) |
| Do you provide a way for users to request that their data is deleted? | Yes: Profile → Delete some data or Delete account, or email info@stawi.org |
| Account deletion URL | https://daymark.stawi.org/delete-account/ |
| Can users ask for some or all of their data to be deleted without deleting their account? | Yes |
| Data deletion URL | https://daymark.stawi.org/delete-account/ (the same page covers both) |
| Privacy policy URL | https://daymark.stawi.org/privacy/ |

## Data types collected
Daymark **shares** no data with third parties. Cloudflare (traffic and backups) is a service provider processing data on our behalf, which Play does not count as sharing.

| Data type | Collected | Shared | Optional? | Purposes |
|---|---|---|---|---|
| Personal info → Name | Yes | No | Required | App functionality, Account management |
| Personal info → User IDs | Yes | No | Required | App functionality, Account management |
| App activity → Other user-generated content (tracks, entries, notes, and reports with the reported content) | Yes | No | Required | App functionality |
| Location → Precise location | Yes | No | Optional (asked on first record; "Save location with entries" switch in Profile) | App functionality |
| Location → Approximate location | Yes | No | Optional (same switch) | App functionality |
| Device or other IDs → Device or other IDs (random per-install ID `daymark-<uuid>`, sent only with location points) | Yes | No | Optional (only sent when location is on) | App functionality |
| Photos (profile picture link from Stawi profile; the image itself isn't uploaded by Daymark) | No | No | n/a | n/a |

Not collected: contacts, financial info, messages, app interactions or analytics, crash logs, health info as a structured category. Users may type health or financial figures into a track, which is declared above as user-generated content.

## Location details
- **What is collected:** the phone's coordinates when an entry is recorded (foreground only, no background location permission; manifest declares `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION`), plus the town and country the phone's geocoder derives from them.
- **Where it goes:** coordinates to Stawi's geolocation service (api.stawi.org/geolocation) with a random per-install device ID and the user's profile id; kept while the account exists and deleted on account deletion, visible only to the user. Town and country are stored with the entry on Stawi's server, kept with the entry, visible only to the user.
- **Why:** app functionality only: the user's own places timeline and anonymous rankings (town and country only, aggregated; no one's place or values are shown). Not used for ads, analytics or personalisation, and not shared. Stawi's location service and Cloudflare act for Daymark, so no sharing is declared.
- **User control:** optional. In-app prominent disclosure before the system prompt; "Save location with entries" switch in Profile; "Include me in anonymous rankings" switch in Profile and a per-track switch.
- **Deletion:** the user can erase places, entries or the account in the app. Town and country go at once; the points in the geolocation service within 30 days (`docs/store/operator-deletion.md`).

## Processing
- Data isn't processed ephemerally: it's stored to sync between devices.
- Collection of account data and tracks is required, because the app can't work without them. Location collection is optional.
