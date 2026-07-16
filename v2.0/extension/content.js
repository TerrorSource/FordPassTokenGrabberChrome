// Ford Token Grabber - content script
// Renders the captured token in a copyable balloon (top-right).

(function () {
  "use strict";

  let alreadyShown = false;
  let balloon = null;

  function ensureBalloon() {
    if (balloon) return balloon;
    balloon = document.createElement("div");
    balloon.style.cssText =
      "position:fixed;top:16px;right:16px;z-index:2147483647;" +
      "background:#066fef;color:#fff;padding:12px 16px;" +
      "border-radius:8px;font-family:Arial,Helvetica,sans-serif;" +
      "font-size:13px;box-shadow:0 4px 14px rgba(0,0,0,0.35);max-width:420px;";
    balloon.textContent = "FordPass Token Grabber is active — waiting for token…";
    (document.body || document.documentElement).appendChild(balloon);
    return balloon;
  }

  function initBalloon() {
    if (document.body) ensureBalloon();
    else document.addEventListener("DOMContentLoaded", ensureBalloon);
  }

  function showToken(tokenUrl) {
    if (alreadyShown) return;
    alreadyShown = true;

    const render = function () {
      const b = ensureBalloon();
      b.textContent = "";
      b.style.background = "#0a7d2c";

      const title = document.createElement("div");
      title.textContent = "Ford token found";
      title.style.cssText = "font-weight:bold;font-size:14px;margin-bottom:8px;";

      const info = document.createElement("div");
      info.textContent =
        "Copy the full URL and paste it into the Home Assistant / FordPass setup dialog:";
      info.style.cssText = "font-size:12px;margin-bottom:8px;line-height:1.4;";

      const ta = document.createElement("textarea");
      ta.value = tokenUrl;
      ta.readOnly = true;
      ta.style.cssText =
        "width:100%;height:110px;box-sizing:border-box;padding:8px;" +
        "font-family:monospace;font-size:11px;word-break:break-all;" +
        "border:none;border-radius:6px;resize:vertical;color:#111;";

      const copyBtn = document.createElement("button");
      copyBtn.textContent = "Copy to clipboard";
      copyBtn.style.cssText =
        "margin-top:8px;padding:8px 14px;background:#fff;color:#0a7d2c;" +
        "border:none;border-radius:6px;cursor:pointer;font-size:13px;font-weight:bold;";
      copyBtn.onclick = function () {
        ta.select();
        try { navigator.clipboard.writeText(tokenUrl); }
        catch (e) { document.execCommand("copy"); }
        copyBtn.textContent = "Copied!";
      };

      b.appendChild(title);
      b.appendChild(info);
      b.appendChild(ta);
      b.appendChild(copyBtn);
      ta.focus();
      ta.select();
    };

    if (document.body) render();
    else document.addEventListener("DOMContentLoaded", render);

    console.log("[FordPass Token Grabber] Token URL:", tokenUrl);
  }

  chrome.runtime.onMessage.addListener(function (msg) {
    if (msg && msg.type === "FORD_TOKEN" && msg.url) showToken(msg.url);
  });

  // In case the token was captured just before this frame loaded.
  try {
    chrome.storage.local.get(["fordToken", "fordTokenTs"], function (res) {
      if (res && res.fordToken && res.fordTokenTs &&
          Date.now() - res.fordTokenTs < 120000) {
        showToken(res.fordToken);
      }
    });
  } catch (e) {}

  initBalloon();
  console.log("[FordPass Token Grabber] content script active on", location.hostname);
})();
