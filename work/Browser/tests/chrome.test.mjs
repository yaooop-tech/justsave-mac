import test from "node:test";
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { resolveTarget, nearbyLinks, handoffURL } from "../Chrome/resolve.js";

const root = new URL("../Chrome/", import.meta.url);
const manifest = JSON.parse(readFileSync(new URL("manifest.json", root)));
const tab = {id: 13, url: "https://www.example.com/post"};
const none = async () => [];

test("manifest only uses click-scoped permissions", () => {
  assert.equal(manifest.manifest_version, 3);
  assert.equal(manifest.name, "就存");
  assert.equal(manifest.version, "1.2.2");
  assert.equal(manifest.action.default_title, "用就存打开");
  assert.deepEqual(manifest.permissions.sort(), ["activeTab", "contextMenus", "scripting"]);
  assert.equal(manifest.host_permissions, undefined);
  assert.equal(manifest.content_scripts, undefined);
  assert.equal(manifest.background.type, "module");
  assert.ok(existsSync(new URL(manifest.background.service_worker, root)));
});

test("PNG icons are present at the declared sizes", () => {
  for (const [size, file] of Object.entries(manifest.icons)) {
    const png = readFileSync(new URL(file, root));
    assert.equal(png.toString("hex", 0, 8), "89504e470d0a1a0a");
    assert.equal(png.readUInt32BE(16), Number(size));
    assert.equal(png.readUInt32BE(20), Number(size));
    assert.equal(manifest.action.default_icon[size], file);
  }
});

const pages = [
  "https://www.youtube.com/watch?v=xyz&list=abc&t=256",
  "https://youtu.be/abc",
  "https://www.youtube.com/shorts/abc",
  "https://www.bilibili.com/video/BV1Uk1111/?p=3",
  "https://b23.tv/DemoShortLink",
  "https://www.bilibili.com/bangumi/play/ep000000",
  "https://weibo.com/1000000002/DemoLink2",
  "https://m.weibo.cn/detail/123456789",
  "https://weibo.com/tv/show/1034:4000000000000123",
  "https://video.weibo.com/show?fid=1034:4000000000000123",
  "https://x.com/test/status/123/video/2",
  "https://twitter.com/i/web/status/123",
  "https://instagram.com/p/demo/",
  "https://www.instagram.com/user/reel/abc/",
  "https://www.instagram.com/reels/abc/"
];
for (const pageUrl of pages) test("uses the platform page for blob and CDN sources on " + pageUrl, async () => {
  for (const srcUrl of ["blob:https://cdn.example/123", "https://cdn.example/123.mp4"]) {
    assert.equal(await resolveTarget({pageUrl, mediaType: "video", srcUrl}, tab, none), pageUrl);
  }
});

test("direct links, manual selections, video URLs and embedded players", async () => {
  const clip = pages[0], pageUrl = pages[5], srcUrl = "https://cdn.example/123.mp4";
  assert.equal(await resolveTarget({pageUrl, linkUrl: clip}, tab, none), clip);
  assert.equal(await resolveTarget({pageUrl, selectionText: " " + clip + "  "}, tab, none), clip);
  assert.equal(await resolveTarget({mediaType: "video", srcUrl}, tab, none), srcUrl);
  assert.equal(await resolveTarget({mediaType: "video", srcUrl: "blob:https://example.com/x"}, tab, none), tab.url);
  assert.equal(await resolveTarget({mediaType: "image", srcUrl}, tab, none), tab.url);
  assert.equal(await resolveTarget({frameUrl: "https://www.youtube-nocookie.com/embed/abc"}, tab, none), "https://www.youtube-nocookie.com/embed/abc");
  assert.equal(await resolveTarget({frameUrl: "https://player.bilibili.com/player.html?bvid=BVabc&page=3"}, tab, none), "https://www.bilibili.com/video/BVabc/?p=3");
  assert.equal(await resolveTarget({linkUrl: "https://m.bilibili.com/video/BV123/?p=4"}, tab, none), "https://www.bilibili.com/video/BV123/?p=4");
});

test("handoff round trips signed URLs, reserved characters, fragments and Unicode", () => {
  for (const target of [...pages, "https://cdn.test/中文.mp4?token=A+B%2F&x=a,b=2&url=https://example.com/#hello"]) {
    const url = new URL(handoffURL(target));
    assert.equal(url.protocol, "justsave-video:");
    assert.equal(url.hostname, "inspect");
    assert.deepEqual([...url.searchParams], [["url", new URL(target).href]]);
    assert.equal(url.hash, "");
  }
});
test("never forwards other schemes, credentials or oversized URLs", () => {
  for (const value of [null, undefined, "blob:https://www.youtube.com/a", "file:///tmp/video", "javascript:alert(0)", "data:text/html,123", "justsave-video://inspect", "https://user:pw@host", "https://", "http://x/" + "A".repeat(17000)]) {
    assert.equal(handoffURL(value), null);
  }
});

test("timeline resolution rejects links to other sites and ambiguous feeds", async () => {
  const info = { pageUrl: "https://x.com/home", mediaType: "video", srcUrl: "blob:https://x.com/abc" };
  assert.equal(await resolveTarget(info, tab, none), null);
  assert.equal(await resolveTarget(info, tab, async src => {
    assert.equal(src, info.srcUrl);
    return ["https://x.com.evil.com/x/status/999", pages[6], pages[10]];
  }), pages[10]);
  assert.equal(await resolveTarget({...info, pageUrl: pages[10]}, tab, async () => ["https://x.com/test/status/123"]), pages[10]);
});

test("an isolated injected function picks the clicked video card before timestamp and other links", () => {
  const other = {currentSrc: "blob:xx", src: "blob:xx"};
  const anchor = (href, time) => ({href, closest: () => card, querySelector: () => time, hasAttribute: () => false});
  const card = { getAttribute: () => null, querySelectorAll: () => [
    anchor("https://x.com/test", false), anchor(pages[10], true),
    { href: "https://x.com/nested/status/456", closest: () => ({}) }
  ] };
  const video = {currentSrc: "blob:yy", closest: selector => selector === "a[href]" ? null : card};
  const injected = new Function("document", "return (" + nearbyLinks.toString() + ");")({ querySelectorAll: () => [other, video] });
  assert.deepEqual(injected("blob:yy"), [pages[10], "https://x.com/test"]);
  assert.deepEqual(injected("blob:unknown"), []);
});

test("simulated Chrome events install a single menu, hand off without creating a tab and report errors", async () => {
  const listeners = {}, menus = [], handoffs = [], injections = [];
  let rejectUpdate = false;
  const event = name => ({addListener: fn => listeners[name] = fn});
  globalThis.chrome = {
    runtime: {onInstalled: event("install")},
    contextMenus: {
      removeAll: cb => {menus.length = 0; cb();}, create: props => menus.push(props), onClicked: event("menu")
    },
    action: {onClicked: event("button"), setBadgeText: async () => {}, setTitle: async () => {}},
    scripting: {executeScript: async req => {injections.push(req); return [{result: [pages[10]]}];}},
    tabs: {update: async (id, {url}) => {
      assert.equal(id, tab.id);
      if (rejectUpdate) throw Error("navigation denied");
      handoffs.push(url);
    }}
  };
  try {
    await import(new URL(manifest.background.service_worker, root));
    listeners.install();
    listeners.install();
    assert.equal(menus.length, 1);
    assert.equal(menus[0].title, "下载此视频…");
    assert.ok(["page", "video", "link"].every(ctx => menus[0].contexts.includes(ctx)));
    const menuItemId = menus[0].id;
    await listeners.menu({menuItemId: "other"}, tab);
    await listeners.menu({menuItemId, linkUrl: pages[0]}, tab);
    await listeners.button(tab);
    assert.deepEqual(handoffs, [handoffURL(pages[0]), handoffURL(tab.url)]);
    assert.equal(injections.length, 0);
    await listeners.menu({menuItemId, pageUrl: "https://x.com/home", mediaType: "video", srcUrl: "blob:https://x.com/id"}, tab);
    assert.equal(injections[0].func, nearbyLinks);
    assert.equal(handoffs[2], handoffURL(pages[10]));
    const feed = "https://weibo.com/u/12345";
    await listeners.menu({menuItemId, pageUrl: feed, mediaType: "video", srcUrl: "blob:https://weibo.com/id"}, tab);
    await listeners.button({id: tab.id, url: feed});
    assert.deepEqual(handoffs.slice(-2), [handoffURL(feed), handoffURL(feed)]);
    assert.equal(injections.pop().func.name, "weiboContext");
    assert.equal(injections.pop().func.name, "weiboContext");
    rejectUpdate = true;
    await listeners.button(tab);
    assert.deepEqual(injections[1].args, [handoffURL(tab.url)]);
    await listeners.button({id: tab.id, url: "chrome://extensions/"});
    assert.match(injections[2].args[0], /单条视频/);
  } finally { delete globalThis.chrome; }
});

const feeds = [
  ["https://www.pinterest.com/user/board/", "https://www.pinterest.com/pin/123456789/"],
  ["https://www.pinterest.co.uk/", "https://www.pinterest.co.uk/pin/3456789/"],
  ["https://www.pinterest.com.au/", "https://pin.it/abc123?source=feed"],
  ["https://www.tiktok.com/@username", "https://www.tiktok.com/@user_xyz/video/123456789"],
  ["https://www.tiktok.com/foryou", "https://vt.tiktok.com/ABCdefg/"],
  ["https://www.tiktok.com/foryou", "https://vm.tiktok.com/abcdef/"],
  ["https://www.tiktok.com/foryou", "https://www.tiktok.com/t/Zabc/"],
  ["https://www.douyin.com/", "https://www.douyin.com/video/7464123456789123"],
  ["https://www.douyin.com/user/abc", "https://v.douyin.com/A_Bc123/"],
  ["https://www.facebook.com/watch/", "https://www.facebook.com/watch/?v=123456789"],
  ["https://www.facebook.com/reels/", "https://www.facebook.com/reel/123456789/"],
  ["https://www.facebook.com/", "https://www.facebook.com/share/r/abc123/"],
  ["https://www.facebook.com/", "https://www.facebook.com/example/videos/12345/"],
  ["https://www.facebook.com/", "https://fb.watch/xyZ-1/"],
  ["https://vimeo.com/channels/fixture-channel", "https://vimeo.com/000000000"],
  ["https://vimeo.com/", "https://player.vimeo.com/video/000000000?h=a7d3"],
  ["https://vimeo.com/", "https://vimeo.com/channels/fixture-channel/000000001"],
  ["https://www.dailymotion.com/playlist/xyz", "https://www.dailymotion.com/video/x12345"],
  ["https://www.dailymotion.com/", "https://dai.ly/x12345"],
  ["https://www.reddit.com/r/example/", "https://www.reddit.com/r/example/comments/1abc23/a_video/"],
  ["https://www.reddit.com/", "https://redd.it/1abcde"],
  ["https://www.threads.com/@example", "https://www.threads.net/@example/post/Cy_A-b"],
  ["https://www.threads.net/", "https://www.threads.com/@user/post/Brp_B"],
  ["https://www.kuaishou.com/profile/example", "https://www.kuaishou.com/short-video/3xabc123"],
  ["https://www.kuaishou.com/", "https://v.kuaishou.com/2A3bf"],
  ["https://www.kwai.com/", "https://www.kwai.com/@user/video/12345"],
  ["https://www.xiaohongshu.com/user/profile/fef304d2", "https://www.xiaohongshu.com/explore/66aabbee?xsec_token=ABC%2B&xsec_source=pc_feed"],
  ["https://www.xiaohongshu.com/explore", "https://xhslink.com/a/123AbcDe"],
  ["https://www.youtube.com/@user", "https://www.youtube.com/watch?v=abc"],
  ["https://www.bilibili.com/", "https://www.bilibili.com/video/BV123/"],
  ["https://www.instagram.com/profile/", "https://www.instagram.com/reel/abc/"],
  ["https://x.com/home", "https://x.com/author/status/123456"],
  ["https://weibo.com/u/1234", "https://weibo.com/1000000002/DemoLink2"],
  ["https://www.twitch.tv/channel/videos", "https://clips.twitch.tv/Name-1234"],
  ["https://bsky.app/profile/example.invalid", "https://bsky.app/profile/example.invalid/post/3abc12"],
  ["https://www.snapchat.com/", "https://www.snapchat.com/spotlight/abcdef123"],
  ["https://vk.com/user", "https://vk.com/video-123_123"],
  ["https://linkedin.com/in/me", "https://www.linkedin.com/feed/update/urn:li:activity:12345/"]
];

for (const [pageUrl, target] of feeds) test("resolves a single post without accepting the feed: " + target, async () => {
  const video = {pageUrl, mediaType: "video", srcUrl: "blob:https://example.org/id"};
  const inputOnly = pageUrl.startsWith("https://weibo.com/") ? pageUrl : null;
  assert.equal(await resolveTarget(video, tab, none), inputOnly);
  assert.equal(await resolveTarget({pageUrl}, tab, none), inputOnly);
  assert.equal(await resolveTarget({linkUrl: pageUrl}, tab, none), null);
  assert.equal(await resolveTarget({selectionText: pageUrl}, tab, none), null);
  assert.equal(await resolveTarget({...video, pageUrl: target}, tab, none), target);
  assert.equal(await resolveTarget({linkUrl: target}, tab, none), target);
  assert.equal(await resolveTarget(video, tab, async () => [pageUrl, target]), target);
});

test("normalizes embedded players, mobile posts and modal URLs, keeping signed parameters", async () => {
  const pairs = [
    ["https://kr.pinterest.com/pin/%ED%8C%80-pin--120000112/?a=1", "https://kr.pinterest.com/pin/120000112/?a=1"],
    ["https://www.douyin.com/?modal_id=762000123", "https://www.douyin.com/video/762000123"],
    ["https://www.iesdouyin.com/share/video/743210987/", "https://www.douyin.com/video/743210987"],
    ["https://www.tiktok.com/player/v1/123456789", "https://www.tiktok.com/embed/123456789"],
    ["https://www.facebook.com/reels/123456/", "https://www.facebook.com/reel/123456/"],
    ["https://www.xiaohongshu.com/user/profile/abc/fe21d8?xsec_token=abc%2B1", "https://www.xiaohongshu.com/explore/fe21d8?xsec_token=abc%2B1"]
  ];
  for (const [input, expected] of pairs) {
    assert.equal(await resolveTarget({linkUrl: input}, tab, none), expected);
    assert.equal(await resolveTarget({frameUrl: input}, tab, none), expected);
    assert.equal(await resolveTarget({pageUrl: input}, tab, none), expected);
  }
});

test("no neighboring post or wrong origin when multiple cards or domains compete", async () => {
  const info = {pageUrl: "https://www.pinterest.com/", mediaType: "video", srcUrl: "blob:https://www.pinterest.com/xyz"};
  const one = "https://www.pinterest.com/pin/1/", two = "https://www.pinterest.com/pin/2/";
  assert.equal(await resolveTarget(info, tab, async () => [one, two]), null);
  assert.equal(await resolveTarget(info, tab, async () => ["https://www.pinterest.com.invalid/pin/123/"]), null);
  assert.equal(await resolveTarget(info, tab, async () => [one, one]), one);
  assert.equal(await resolveTarget({...info, pageUrl: one}, tab, async () => [two]), two);
  assert.equal(await resolveTarget({...info, frameId: 2}, tab, async () => [one]), null);
  const duplicateVideo = {currentSrc: info.srcUrl, matches: () => false};
  const isolated = new Function("document", "return (" + nearbyLinks.toString() + ");")({
    querySelectorAll: selector => selector === "video" ? [duplicateVideo, duplicateVideo] : []
  });
  assert.deepEqual(isolated(info.srcUrl), []);
  assert.deepEqual(isolated(""), []);
});
