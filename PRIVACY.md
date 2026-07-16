# Privacy Policy

FordPass Token Grabber processes data entirely locally in your browser.

- **What it accesses:** the redirect `Location` header on Ford/Lincoln login
  domains (`login.ford.*`, `login.lincoln.*`) only.
- **What it stores:** the captured `fordapp://.../?code=...` URL in
  `chrome.storage.local`, for at most 2 minutes, so a late-loading frame can
  display it.
- **What it transmits:** nothing. No servers, no analytics, no telemetry.
- **What it shares:** nothing.

You can remove all stored data at any time by removing the extension.
