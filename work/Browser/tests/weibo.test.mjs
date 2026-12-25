import test from "node:test";
import assert from "node:assert/strict";
import {resolveBrowserTarget, resolveTarget, weiboContext} from "../Chrome/resolve.js";

const feed = "https://weibo.com/u/1000000001?tabtype=video";
const post = "https://weibo.com/1000000001/DemoLink1";
const other = "https://weibo.com/1000000002/DemoLink2";
const source = "https://f.video.weibocdn.com/000/path/movie.mp4?token=a%2B%2F&x=10";
const tv = "https://weibo.com/tv/show/1034:4000000000000124";
const mobile = "https://m.weibo.cn/detail/4000000000000125";
const tab = {id: 12, url: feed};
const blob = "blob:https://weibo.com/demo";
const none = async () => [];

for (const [raw, expected] of [
  [feed + "&layerid=4000000000000125", mobile],
  [post + "?layerid=4000000000000125", mobile],
  ["https://weibo.com/tv/show/1034%3A4000000000000124", tv],
  ["https://video.weibo.com/show?from=feed&fid=1034%3A4000000000000124", tv],
  ["https://m.weibo.cn/s/video/index?object_id=1034%3A4000000000000124", tv],
  ["https://weibo.cn/comment/DemoLink1", "https://m.weibo.cn/detail/DemoLink1"],
  ["https://weibo.com/tv/show/1034%3A0123456789abcdef0123456789abcdef", "https://weibo.com/tv/show/1034:0123456789abcdef0123456789abcdef"]
]) test("normalizes Weibo page and direct links: " + raw, async () => {
  for (const key of ["pageUrl", "linkUrl", "frameUrl", "selectionText"]) {
    assert.equal(await resolveTarget({[key]: raw}, tab, none), expected);
  }
});

test("keeps direct streams or the current page when injection fails", async () => {
  const denied = async () => { throw Error("injection denied"); };
  assert.equal(await resolveTarget({mediaType: "video", srcUrl: source}, tab, denied), source);
  assert.equal(await resolveTarget({mediaType: "video", srcUrl: blob}, tab, denied), feed);
  assert.equal(await resolveTarget({mediaType: "image", srcUrl: "https://img.example/avatar"}, tab, denied), feed);
  assert.equal(await resolveTarget({linkUrl: "https://weibo.com/u/1234"}, tab, denied), feed);
  assert.equal(await resolveTarget({}, tab, denied), feed);
  assert.equal(await resolveTarget({}, tab, async () => [[post, other]].flat()), feed);
  assert.equal(await resolveTarget({}, tab, async () => ["https://fakeweibo.com/1234/abcd", "https://t.cn/abc"]), feed);
});

function makeCard(mid) {
  const videos = [], links = [];
  const card = {
    getAttribute: name => name === "data-mid" ? mid : null,
    querySelectorAll: q => q === "video" ? videos : q === "a[href]" ? links : [],
    addLink(href, time = false, owner = card) {
      links.push({href, closest: () => owner, querySelector: () => time, matches: () => false});
    },
    addPlayer(currentSrc, options = {}) {
      const attrs = options.attrs || {};
      const player = {
        currentSrc,
        src: currentSrc,
        paused: !options.playing, readyState: 3, ended: false,
        parentElement: card,
        matches: q => options.iframe ? q === "iframe" : q === "video",
        getAttribute: name => attrs[name],
        querySelectorAll: q => q === "source[src]" && options.source ? [{src: options.source}] : [],
        getBoundingClientRect: () => ({top: options.offscreen ? 2000 : 10, bottom: 2200, left: 20, right: 320, height: 200, width: 300}),
        closest: q => q === "a[href]" ? null : q.includes("article") ? card : player
      };
      if (!options.iframe) videos.push(player);
      return player;
    }
  };
  return card;
}

// Recreate the same isolated-function boundary as scripting.executeScript.
// No page globals, module references or persistent content script are available.
function dom(videos, {frames = [], hover = null, focus = null} = {}) {
  const doc = {
    fullscreenElement: focus,
    querySelectorAll: q => ({"video": videos, "iframe[src]": frames, ":hover": hover ? [hover] : []})[q] || []
  };
  const injected = new Function("document", "location", "innerWidth", "innerHeight", "getComputedStyle",
    "return (" + weiboContext.toString() + ");")(doc, {href: feed}, 1024, 768, () => ({}));
  return async (_src, opts) => injected(opts);
}
const right = srcUrl => ({mediaType: "video", srcUrl, pageUrl: feed, menuItemId: "justsave-inspect"});

test("a clicked blob wins over playing neighbors and excludes a nested quote", async () => {
  const cardA = makeCard(), cardB = makeCard();
  const a = cardA.addPlayer(blob), b = cardB.addPlayer("blob:https://weibo.com/other", {playing: true});
  cardA.addLink(other, true, cardB);
  cardA.addLink("https://t.cn/demo");
  cardA.addLink(post, true);
  cardB.addLink(other, true);
  assert.equal(await resolveTarget(right(blob), tab, dom([a,b])), post);
  assert.equal(await resolveTarget(right("blob:https://weibo.com/expired"), tab, dom([a,b])), feed);
  assert.equal(await resolveTarget({pageUrl: feed}, tab, dom([a,b], {hover: a})), post);
  assert.equal(await resolveTarget({}, tab, dom([a,b], {hover: a})), other);
  assert.equal(await resolveTarget({}, tab, dom([a,b], {focus: a})), post);
});

test("toolbar uses one visible player and refuses two equally plausible players", async () => {
  const card = makeCard("4000000000000125");
  const a = card.addPlayer(blob);
  const b = makeCard().addPlayer(source, {offscreen: true, playing: true});
  assert.equal(await resolveTarget({}, tab, dom([a,b])), mobile);
  const c = makeCard().addPlayer(source);
  assert.equal(await resolveTarget({}, tab, dom([a,c])), feed);
  a.paused = c.paused = false;
  assert.equal(await resolveTarget({}, tab, dom([a,c])), feed);
  assert.equal(await resolveTarget({pageUrl: feed}, tab, dom([a,c])), feed);
  assert.equal(await resolveTarget({}, tab, dom([])), feed);
});

test("prefer player-specific fid in a multi-video post, otherwise use an exact media URL", async () => {
  const card = makeCard();
  card.addLink(other, true);
  const a = card.addPlayer(blob, {attrs: {"data-fid": "1034:4000000000000124"}});
  const b = card.addPlayer(source);
  assert.equal(await resolveTarget(right(blob), tab, dom([a,b])), tv);
  assert.equal(await resolveTarget(right(source), tab, dom([a,b])), source);
  const c = makeCard().addPlayer("blob:https://weibo.com/xx", {source});
  assert.equal(await resolveTarget({}, tab, dom([c])), source);
});

test("cross-origin frame fallback uses only its enclosing post", async () => {
  const card = makeCard();
  card.addLink(post, true);
  const frameUrl = "https://player.example/embed";
  const child = card.addPlayer(frameUrl, {iframe: true});
  const foreign = makeCard().addPlayer(source, {playing: true});
  const lookup = dom([foreign], {frames: [child]});
  const run = async ({target, args}) => {
    if (target.frameIds) throw Error("no cross-origin access");
    return [{result: await lookup("", args[0])}];
  };
  const api = {scripting: {executeScript: run}};
  assert.equal(await resolveBrowserTarget(api, {...right(blob), frameId: 2, frameUrl}, tab), post);
  assert.equal(await resolveBrowserTarget(api, {...right(blob), frameId: 2, frameUrl: frameUrl + "/missing"}, tab), feed);
  assert.equal(await resolveBrowserTarget(api, {...right(blob), frameId: 2, frameUrl: tv}, tab), tv);
});

test("when a tab URL is temporarily absent recover it from its own tab ID", async () => {
  const api = {
    scripting: {executeScript: async () => { throw Error(); }},
    tabs: {get: async id => { assert.equal(id, tab.id); return tab; }}
  };
  assert.equal(await resolveBrowserTarget(api, {}, {id: tab.id}), feed);
});
