import assert from "node:assert/strict";
import {test} from "node:test";
import {pathToFileURL} from "node:url";
import {resolve} from "node:path";
import {readFileSync} from "node:fs";

const resources = process.env.SAFARI_EXTENSION
  ? pathToFileURL(resolve(process.env.SAFARI_EXTENSION) + "/Contents/Resources/")
  : new URL("../Resources/", import.meta.url);
const source = readFileSync(new URL("background.js", resources), "utf8");
const resolver = process.env.SAFARI_EXTENSION
  ? new URL("resolve.js", resources) : new URL("../../Chrome/resolve.js", import.meta.url);
const background = "data:text/javascript;charset=utf-8," + encodeURIComponent(
  source.replace('"./resolve.js"', JSON.stringify(resolver.href))
);
const tab = { id: 1, url: "https://www.youtube.com/watch?v=abc&list=def#item" };
const observed = { messages: [], navigations: [], hints: [] };
const listeners = {};
const event = key => ({ addListener: callback => listeners[key] = callback });
const nearby = "https://x.com/example/status/123/video/1";
let menu, denyMessage = false, denyNavigation = false, denyInjection = false;
let weiboResult;
const scripts = [];
globalThis.browser = {
  contextMenus: {
    removeAll: callback => callback(),
    create: details => menu = details,
    onClicked: event("menu")
  },
  action: {
    onClicked: event("button"),
    setTitle: async item => observed.hints.push(item.title),
    setBadgeText: async () => {}
  },
  runtime: {sendNativeMessage: async (app, message) => {
    observed.messages.push({app, message});
    if (denyMessage) throw new Error("Test dispatch failure");
    return {opened: true};
  }},
  tabs: {update: async (_tabId, {url}) => {
    if (denyNavigation) throw new Error("Test URL failure");
    observed.navigations.push(url);
  }},
  scripting: {executeScript: async req => {
    scripts.push(req);
    if (denyInjection) throw Error("no activeTab permission");
    if (req.func.name === "weiboContext") return [{result: weiboResult}];
    return [{ result: req.func.name === "nearbyLinks" ? [nearby] : tab.url }];
  }}
};
await import(background);
const click = (info, target = tab) => listeners.menu({ menuItemId: menu.id, ...info }, target);

test("Register Safari menu contexts for HTTP(S) and explicit actions only", () => {
  for (const scope of ["page", "video", "link", "frame", "tab"]) assert(menu.contexts.includes(scope));
  assert.deepEqual(menu.documentUrlPatterns, ["https://*/*", "http://*/*"]);
  assert.equal(menu.icons, "menu-light.svg");
  assert.deepEqual(menu.iconVariants, [
    {"16": "menu-light.svg", colorSchemes: ["light"]},
    {"16": "menu-dark.svg", colorSchemes: ["dark"]}
  ]);
});
test("Send one native message with the video URL only", async () => {
  await click({mediaType: "video", srcUrl: "blob:https://cdn.example.net/123"});
  assert.deepEqual(observed.messages, [{app: "org.justsave.mac", message: {url: tab.url}}]);
  assert.equal(observed.navigations.length, 0);
});
test("Inspect an explicit link, a post in a timeline and a tab without a supplied title/URL", async () => {
  const linkUrl = "https://www.bilibili.com/video/BV1abc/?p=2";
  await click({linkUrl});
  await click({pageUrl: "https://x.com/home", mediaType: "video", srcUrl: "blob:https://x.com/123"});
  await listeners.button({id: tab.id});
  assert.deepEqual(observed.messages.slice(-3).map(x => x.message.url), [linkUrl, nearby, tab.url]);
});
test("Ignore other extension actions and non-web tabs", async () => {
  const count = observed.messages.length;
  await listeners.menu({menuItemId: "other"}, tab);
  await listeners.button({id: tab.id, url: "file:///tmp/movie.mp4"});
  assert.equal(observed.messages.length, count);
  assert.match(observed.hints.at(-1), /单条视频/);
});
test("Weibo toolbar, page and subframe send a single post or open the input UI", async () => {
  const pageUrl = "https://weibo.com/u/12345";
  const feed = {id: 1, url: pageUrl};
  const post = "https://weibo.com/12345/DemoLink3";
  weiboResult = {groups: [[post]]};
  await click({pageUrl}, feed);
  await listeners.button(feed);
  assert.equal(scripts.at(-1).args[0].toolbar, true);
  await click({pageUrl, frameId: 29, mediaType: "video", srcUrl: "blob:https://weibo.com/123"}, feed);
  assert.deepEqual(scripts.at(-1).target, {tabId: 1, frameIds: [29]});
  assert.deepEqual(observed.messages.slice(-3).map(m => m.message.url), [post, post, post]);
  denyInjection = true;
  await listeners.button(feed);
  await click({pageUrl}, feed);
  await click({mediaType: "video", srcUrl: "blob:https://weibo.com/123"}, feed);
  assert.deepEqual(observed.messages.slice(-3).map(m => m.message.url), [pageUrl, pageUrl, pageUrl]);
  assert.equal(observed.navigations.length, 0);
  denyInjection = false;
});
test("Fall back to registered scheme when native messaging fails, show a hint when both fail", async () => {
  denyMessage = true;
  await listeners.button(tab);
  assert.equal(observed.navigations.length, 1);
  assert.equal(observed.navigations[0], "justsave-video://inspect?url=" + encodeURIComponent(tab.url));
  denyNavigation = true;
  await listeners.button(tab);
  assert.match(observed.hints.at(-1), /无法打开应用/);
});


test("Still installs a menu when icons are unsupported", async () => {
  for (const kind of ["throw", "callback", "promise"]) {
    const attempts = [];
    browser.contextMenus.create = (details, done) => {
      attempts.push(details);
      if (details.icons) {
        if (kind === "throw") throw Error("Unsupported icons");
        if (kind === "promise") return Promise.reject(Error("Unsupported icons"));
        browser.runtime.lastError = {message: "Unsupported icons"};
        done();
        delete browser.runtime.lastError;
      }
    };
    await import(background + "#" + kind);
    assert.equal(attempts.length, 2);
    assert.equal(attempts[1].icons, undefined);
    assert.equal(attempts[1].title, "下载此视频…");
  }
});
