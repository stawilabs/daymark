# Google Play Data safety answers: Daymark

These answers match the code as of 17 Dec 2026: no analytics, crash reporting or ad SDKs. Sign-in goes through the Stawi account service. Data is stored on the device (Drift) and in Supabase (EU).

## Overview
| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | Yes |
| Is all of the user data collected by your app encrypted in transit? | Yes (HTTPS only) |
| Do you provide a way for users to request that their data is deleted? | Yes: Profile → Delete account, or email info@stawi.org |
| Account deletion URL | (public privacy policy link, section "Deleting your account") |

## Data types collected
Daymark **shares** no data with third parties. Supabase is a service provider processing data on our behalf, which Play does not count as sharing.

| Data type | Collected | Shared | Optional? | Purposes |
|---|---|---|---|---|
| Personal info → Name | Yes | No | Required | App functionality, Account management |
| Personal info → User IDs | Yes | No | Required | App functionality, Account management |
| App activity → Other user-generated content (tracks, entries, notes) | Yes | No | Required | App functionality |
| Photos (profile picture link from Stawi profile; the image itself isn't uploaded by Daymark) | No | No | n/a | n/a |

Not collected: location, contacts, financial info, messages, device or other IDs, app interactions or analytics, crash logs, health info as a structured category. Users may type health or financial figures into a track, which is declared above as user-generated content.

## Processing
- Data isn't processed ephemerally: it's stored to sync between devices.
- Collection is required, because the app can't work without an account and the tracks you record.
