import { resolveBrowserTarget, handoffURL } from "./resolve.js";

const id = "justsave-inspect";
const title = "用就存打开";

chrome.runtime.onInstalled.addListener(() => {
  chrome.contextMenus.removeAll(() => {
    chrome.contextMenus.create({
      id,
      title: "下载此视频…",
      contexts: ["video", "page", "frame", "link", "selection", "image"],
      documentUrlPatterns: ["https://*/*", "http://*/*"]
    });
  });
});

async function showHint(tabId, message) {
  try {
    await chrome.scripting.executeScript({
      target: { tabId },
      func: text => {
        const note = document.createElement("div");
        note.setAttribute("role", "status");
        note.style.cssText = "position:fixed;left:50%;bottom:36px;transform:translateX(-50%);z-index:2147483647;" +
          "font:14px/1.6 -apple-system,sans-serif;color:white;background:rgba(28,28,30,.92);border-radius:16px;" +
          "padding:12px 20px;box-shadow:0 6px 28px #0003;pointer-events:none;max-width:80vw;width:max-content";
        note.textContent = "就存　" + text;
        document.documentElement.append(note);
        setTimeout(() => note.remove(), 4500);
      },
      args: [message]
    });
  } catch {
    // Internal pages disallow script injection. Let the toolbar explain why.
    await chrome.action.setTitle({ tabId, title: message }).catch(() => {});
    await chrome.action.setBadgeText({ tabId, text: "!" }).catch(() => {});
  }
}

async function send(info, tab) {
  const tabId = tab?.id;
  if (!Number.isInteger(tabId) || tabId < 0) return;
  const target = { tabId };
  const url = handoffURL(await resolveBrowserTarget(chrome, info, tab));
  if (!url) return showHint(tabId, "请打开单条视频或帖子，再点就存图标。也可复制链接到应用内。");

  // Update the invoking tab with the external protocol. No throwaway tabs,
  // no persistent page access and no background request to the media site.
  try {
    await chrome.tabs.update(tabId, { url });
  } catch {
    try {
      await chrome.scripting.executeScript({ target, func: dest => location.assign(dest), args: [url] });
    } catch {
      return showHint(tabId, "无法打开应用。请先启动一次就存，或复制链接到应用内。");
    }
  }
  await chrome.action.setBadgeText({ tabId, text: "" }).catch(() => {});
  await chrome.action.setTitle({ tabId, title }).catch(() => {});
}

chrome.contextMenus.onClicked.addListener((info, tab) => {
  if (info.menuItemId === id) return send(info, tab);
});
chrome.action.onClicked.addListener(tab => send({}, tab));
