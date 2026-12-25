import { resolveBrowserTarget, handoffURL } from "./resolve.js";

const menuID = "justsave-inspect";
const buttonTitle = "用就存打开";

// Safari may recreate this background page when the extension is re-enabled.
browser.contextMenus.removeAll(() => {
  const item = {
    id: menuID,
    title: "下载此视频…",
    contexts: ["page", "frame", "video", "link", "selection", "image", "tab"],
    documentUrlPatterns: ["https://*/*", "http://*/*"]
  };
  // Older WebKit builds may reject icons either synchronously or by callback.
  let retried = false;
  function retryPlain() {
    if (retried) return;
    retried = true;
    browser.contextMenus.create(item);
  }
  try {
    const registered = browser.contextMenus.create({
      ...item,
      icons: "menu-light.svg",
      iconVariants: [
        { "16": "menu-light.svg", colorSchemes: ["light"] },
        { "16": "menu-dark.svg", colorSchemes: ["dark"] }
      ]
    }, () => {
      if (browser.runtime.lastError) retryPlain();
    });
    registered?.catch?.(retryPlain);
  } catch {
    retryPlain();
  }
});

async function setHint(tabId, text) {
  await Promise.allSettled([
    browser.action.setTitle({ tabId, title: text || buttonTitle }),
    browser.action.setBadgeText({ tabId, text: text ? "!" : "" })
  ]);
  if (!text) return;
  try {
    await browser.scripting.executeScript({
      target: { tabId }, args: [text],
      func: hint => {
        const node = document.createElement("div");
        node.setAttribute("role", "status");
        node.textContent = "就存　" + hint;
        node.style.cssText = "position:fixed;bottom:36px;left:50%;transform:translateX(-50%);" +
          "z-index:2147483647;font:14px/1.6 -apple-system,sans-serif;color:white;padding:12px 18px;" +
          "background:rgba(28,28,30,.92);border-radius:16px;max-width:82vw;pointer-events:none";
        document.documentElement.append(node);
        setTimeout(() => node.remove(), 4500);
      }
    });
  } catch {
    // Some pages, including Safari's start page, only support the toolbar hint.
  }
}

async function inspect(info, tab) {
  const tabId = tab?.id;
  if (!Number.isInteger(tabId) || tabId < 0) return;
  const url = await resolveBrowserTarget(browser, info, tab);
  if (!handoffURL(url)) return setHint(tabId, "请打开单条视频或帖子，再点就存图标。也可复制链接到应用内。");

  try {
    const response = await browser.runtime.sendNativeMessage("org.justsave.mac", { url });
    if (response?.opened === true) return setHint(tabId, "");
  } catch { /* Launch Services can also receive the app's registered URL directly. */ }

  try {
    await browser.tabs.update(tabId, { url: handoffURL(url) });
    return setHint(tabId, "");
  } catch {
    return setHint(tabId, "无法打开应用。请先打开就存，或复制链接到应用内。");
  }
}

browser.contextMenus.onClicked.addListener((info, tab) => {
  if (info.menuItemId === menuID) return inspect(info, tab);
});
browser.action.onClicked.addListener(tab => inspect({}, tab));
