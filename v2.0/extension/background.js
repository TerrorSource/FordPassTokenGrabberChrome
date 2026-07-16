// Ford Token Grabber - background service worker (MV3)
//
// Reads the Location header of the fordapp:// / lincolnapp:// OAuth redirect
// directly from the network stack (the same place DevTools shows it), which a
// page-context userscript cannot do for a 3xx redirect to a custom scheme.

// Matches any login.ford.<tld> or login.lincoln.<tld> host, independent of the
// TLD list declared in the manifest.
const HOST_RE = /^login\.(ford|lincoln)\./i;

function isTokenUrl(u) {
  if (typeof u !== "string") return false;
  return (u.indexOf("fordapp://") === 0 || u.indexOf("lincolnapp://") === 0) &&
         u.indexOf("code=") !== -1;
}

function hostFromUrl(u) {
  try { return new URL(u).hostname; } catch (e) { return ""; }
}

function deliver(tabId, tokenUrl) {
  console.log("[FordPass Token Grabber] Captured:", tokenUrl);
  chrome.storage.local.set({ fordToken: tokenUrl, fordTokenTs: Date.now() });
  if (tabId != null && tabId >= 0) {
    chrome.tabs.sendMessage(tabId, { type: "FORD_TOKEN", url: tokenUrl }, () => {
      void chrome.runtime.lastError; // ignore "no receiver" while navigating
    });
  }
}

// Primary: fires when the B2C server returns the 302 with
// Location: fordapp://userauthorized/?code=...
chrome.webRequest.onBeforeRedirect.addListener(
  (details) => {
    if (!HOST_RE.test(hostFromUrl(details.url))) return;
    if (isTokenUrl(details.redirectUrl)) deliver(details.tabId, details.redirectUrl);
  },
  { urls: ["<all_urls>"] }
);

// Fallback: scan Location headers directly.
chrome.webRequest.onHeadersReceived.addListener(
  (details) => {
    if (!HOST_RE.test(hostFromUrl(details.url))) return;
    if (!details.responseHeaders) return;
    for (const h of details.responseHeaders) {
      if (h.name && h.name.toLowerCase() === "location" && isTokenUrl(h.value)) {
        deliver(details.tabId, h.value);
        break;
      }
    }
  },
  { urls: ["<all_urls>"] },
  ["responseHeaders"]
);
