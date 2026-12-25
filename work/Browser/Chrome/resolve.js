// The page supplies only HTTP(S) addresses, never native commands.
function webURL(raw) {
  if (typeof raw !== "string" || !/^https?:\/\//i.test(raw) || raw.length > 16384) return null;
  try {
    const u = new URL(raw);
    if (!u.hostname || u.username || u.password || u.href.length > 16384) return null;
    return u;
  } catch { return null; }
}

const domains = {
  yt: ["youtube.com", "youtube-nocookie.com", "youtu.be"],
  bili: ["bilibili.com", "b23.tv"],
  x: ["twitter.com", "x.com", "t.co"],
  weibo: ["weibo.com", "weibo.cn", "t.cn"],
  ig: ["instagram.com", "instagr.am"],
  pin: ["pin.it"],
  tiktok: ["tiktok.com", "tiktokv.com"],
  douyin: ["douyin.com", "iesdouyin.com"],
  fb: ["facebook.com", "fb.watch", "fb.com"],
  vimeo: ["vimeo.com"],
  dm: ["dailymotion.com", "dailymotion.fr", "dai.ly"],
  reddit: ["reddit.com", "redditmedia.com", "redd.it"],
  threads: ["threads.com", "threads.net"],
  ks: ["kuaishou.com", "gifshow.com", "kwai.com"],
  xhs: ["xiaohongshu.com", "xhslink.com", "rednote.com"],
  twitch: ["twitch.tv"],
  bsky: ["bsky.app", "main.bsky.dev"],
  snap: ["snapchat.com"],
  vk: ["vk.com", "vk.ru", "vkvideo.ru"],
  linkedin: ["linkedin.com", "lnkd.in"]
};
const familyByDomain = new Map(Object.entries(domains).flatMap(([family, hosts]) => hosts.map(host => [host, family])));
const pinterest = /(^|\.)pinterest\.(?:com|fr|de|ch|jp|cl|ca|it|nz|ru|at|pt|es|dk|ph|th|co|nl|info|kr|ie|vn|ec|mx|in|pe|hu|id|tw|be|uk|co\.(?:uk|kr|at|in|nz)|com\.(?:au|mx|uy|vn|ec|py|bo|pe|br))$/;

function site(u) {
  const host = u?.hostname || "";
  if (pinterest.test(host)) return "pin";
  const parts = host.split(".");
  return familyByDomain.get(parts.slice(-2).join(".")) || familyByDomain.get(host) || null;
}

function isClip(u) {
  if (!u) return false;
  const {hostname: host, pathname: path, searchParams: query} = u;
  const digits = field => /^\d+$/.test(query.get(field) || "");
  const short = /^\/[\w-]+\/?$/.test(path);
  switch (site(u)) {
    case "yt":
      return (host === "youtu.be" && short)
        || (path === "/watch" && !!query.get("v"))
        || /^\/(shorts|live|embed|clip|v)\/(?!videoseries(?:\/|$))[\w-]+/.test(path);
    case "bili":
      return (host === "b23.tv" && short)
        || /^\/(video\/[ab]v\w+|bangumi\/play\/\w+|opus\/\d+)/i.test(path)
        || (host === "t.bilibili.com" && /^\/\d+/.test(path))
        || (path.startsWith("/festival/") && !!query.get("bvid"))
        || (host === "live.bilibili.com" && /^\/(?:blanc\/)?\d+/.test(path));
    case "x":
      return (host === "t.co" && short)
        || /^\/(?:(?:i\/web|[^/]+)\/status|statuses|i\/events)\/\d+(?:\/|$)/.test(path)
        || /^\/i\/broadcasts\/\w+/.test(path);
    case "weibo":
      return (host === "t.cn" && short) || !!weiboPost(u);
    case "ig":
      return /^\/(?:[^/]+\/)?(?:p|tv|reels?)\/(?!audio\/)[\w-]+/.test(path)
        || /^\/(?:stories\/[^/]+\/\d+|share\/[\w-]+)/.test(path);
    case "pin":
      return host === "pin.it" ? short : /^\/pin\/\d+\/?$/.test(path);
    case "tiktok":
      return (["vm.tiktok.com", "vt.tiktok.com"].includes(host) && short)
        || /^\/(?:t\/[\w-]+|(?:embed|(?:share|@[^/]+)\/video)\/\d+)\/?$/.test(path);
    case "douyin":
      return (host === "v.douyin.com" && short) || /^\/video\/\d+\/?$/.test(path);
    case "fb":
      return (host === "fb.watch" && short)
        || /^\/(?:reel\/\d+|share\/(?:[vrp]\/)?[\w-]+|[^/]+\/videos\/(?:[^/]+\/)?\d+|(?:groups\/[^/]+|[^/]+)\/(?:posts|permalink)\/[\w-]+)\/?$/.test(path)
        || (/^\/(?:watch(?:\/live)?|(?:video\/)?video\.php|story\.php|permalink\.php|video\/embed)\/?$/.test(path) && ["v","video_id","story_fbid"].some(digits))
        || (path === "/plugins/video.php" && site(webURL(query.get("href"))) === "fb");
    case "vimeo":
      return /^\/(?:(?:video|channels\/[^/]+|groups\/[^/]+\/videos|(?:album|showcase)\/\d+\/video|[^/]+\/review)\/)?\d+(?:\/[a-f\d]+)?\/?$/i.test(path);
    case "dm":
      return (host === "dai.ly" && short) || /^\/(?:embed\/|swf\/)?video\/[\w-]+/.test(path)
        || (/^\/player(?:\/|\.html)/.test(path) && !!query.get("video"));
    case "reddit":
      return (["redd.it", "v.redd.it"].includes(host) && short)
        || /^\/(?:(?:r|user)\/[^/]+\/)?(?:comments|s)\/[\w-]+/.test(path);
    case "threads":
      return /^\/(?:@[^/]+\/post|t)\/[\w-]+\/?$/.test(path);
    case "ks":
      return (["v.kuaishou.com", "v.kwai.com"].includes(host) && short)
        || /^\/(?:short-video|photo|f|s|fw\/photo|@[^/]+\/video)\/[\w-]+\/?$/.test(path);
    case "xhs":
      return host === "xhslink.com" ? /^\/(?:[a-z]\/)?[\w-]+\/?$/.test(path)
        : /^\/(?:explore|discovery\/item)\/[a-f\d]+\/?$/i.test(path);
    case "twitch":
      return (host === "clips.twitch.tv" && (short || !!query.get("clip")))
        || /^\/(?:videos\/\d+|[^/]+\/(?:clip\/[\w-]+|v(?:ideo)?\/\d+))\/?$/.test(path)
        || (host === "player.twitch.tv" && /^v?\d+$/.test(query.get("video") || ""));
    case "bsky":
      return /^\/profile\/[^/]+\/post\/[\w-]+/.test(path);
    case "snap":
      return /^\/spotlight\/[\w-]+/.test(path);
    case "vk":
      return /^\/(?:clip|video)-?\d+_\d+/.test(path) || (path === "/video_ext.php" && digits("id"));
    case "linkedin":
      return (host === "lnkd.in" && short) || /^\/(?:feed\/update\/urn:li:|posts\/[^/]+-activity-\d+)/.test(path);
    default:
      return false;
  }
}

function normalized(u) {
  if (!u) return null;
  const {hostname: host, pathname: path, searchParams: query} = u;
  if (site(u) === "weibo") return weiboPost(u) || u;
  // Retain short links and signed queries. Rewrite known player/modal forms only.
  if (host === "player.bilibili.com") {
    const bvid = query.get("bvid"), aid = query.get("aid");
    const id = /^BV\w+$/i.test(bvid || "") ? bvid : /^\d+$/.test(aid || "") ? "av" + aid : null;
    if (id) {
      const page = query.get("p") || query.get("page");
      return new URL("https://www.bilibili.com/video/" + id + "/" + (/^[1-9]\d*$/.test(page || "") ? "?p=" + page : ""));
    }
  }
  if (host === "m.bilibili.com" && path.startsWith("/video/")) u.hostname = "www.bilibili.com";
  if (pinterest.test(host)) {
    const pin = path.match(/^\/pin\/[^/]+--(\d+)\/?$/);
    if (pin) u.pathname = "/pin/" + pin[1] + "/";
  }
  if (site(u) === "douyin" && host !== "v.douyin.com") {
    const id = query.get("modal_id") || path.match(/^\/(?:share\/)?video\/(\d+)\/?$/)?.[1];
    if (/^\d+$/.test(id || "") && (host !== "www.douyin.com" || path !== "/video/" + id))
      return new URL("https://www.douyin.com/video/" + id);
  }
  if (site(u) === "tiktok" && !["vt.tiktok.com", "vm.tiktok.com"].includes(host)) {
    const id = path.match(/^\/(?:embed\/v2|player\/v1|video|v)\/(\d+)(?:\.html|\/)?$/)?.[1];
    if (id) return new URL("https://www.tiktok.com/embed/" + id);
    if (path.includes("/video/")) u.hostname = "www.tiktok.com";
  }
  if (site(u) === "xhs" && host !== "xhslink.com") {
    const id = path.match(/^\/(?:user\/profile\/[^/]+|search_result)\/([a-f\d]+)\/?$/i)?.[1];
    if (id) u.pathname = "/explore/" + id;
    if (/^\/(?:explore|discovery\/item)\//.test(u.pathname)) u.hostname = "www.xiaohongshu.com";
  }
  if (site(u) === "fb" && /^\/reels\/\d+\/?$/.test(path)) u.pathname = path.replace("/reels/", "/reel/");
  return u;
}

export function handoffURL(target) {
  const safe = webURL(target);
  return safe && "justsave-video://inspect?url=" + encodeURIComponent(safe.href);
}

export async function resolveTarget(info, tab, lookup) {
  const page = normalized(webURL(info.pageUrl) || webURL(tab?.url));
  const frame = normalized(webURL(info.frameUrl));
  const link = normalized(webURL(info.linkUrl));
  const selected = normalized(webURL(info.selectionText?.trim()));
  const video = info.mediaType === "video";
  const src = video && webURL(info.srcUrl);
  const weibo = [page, frame].find(u => site(u) === "weibo" && u.hostname !== "t.cn");
  if (selected) return !site(selected) || isClip(selected) ? selected.href : weibo?.href || null;
  if (isClip(link)) return link.href;
  if (isClip(frame)) return frame.href;
  if (weibo) {
    if (link && !video && !site(link) && info.mediaType !== "image") return link.href;
    return resolveWeibo(info, weibo, lookup);
  }
  if (link && !video) return site(link) ? null : link.href;

  // Do not send board, playlist, channel or profile URLs to the native engine.
  // A clicked post must resolve to one unambiguous permalink in its own card.
  const platform = site(page);
  const canContainReplies = ["x", "ig", "pin", "threads", "fb", "bsky", "reddit"].includes(platform);
  if (platform && (!isClip(page) || (canContainReplies && video && info.srcUrl)) && !info.frameId) {
    const candidates = await lookup(video ? info.srcUrl || "" : "");
    const clips = new Map();
    for (const raw of candidates) {
      const nearby = normalized(webURL(raw));
      if (site(nearby) !== platform || !isClip(nearby)) continue;
      const key = nearby.origin + nearby.pathname.replace(/\/$/, "") + nearby.search;
      if (!clips.has(key)) clips.set(key, nearby.href);
    }
    if (clips.size === 1) {
      const match = new URL(clips.values().next().value);
      if (match.pathname === page.pathname && match.search === page.search) return page.href;
      if (platform === "x" && page.pathname.startsWith(match.pathname + "/video/")) return page.href;
      return match.href;
    }
    if (clips.size > 1) return src && !site(src) ? src.href : null;
  }
  if (isClip(page)) return page.href;
  if (src && (!site(src) || isClip(src))) return src.href;
  if (platform || site(frame)) return null;
  return frame?.href || page?.href || null;
}

// This function is serialized into the page's isolated world. Keep it standalone.
export function nearbyLinks(src) {
  const selector = [
    "article", "[role='article']", "[data-testid='tweet']", "[data-mid]", "[mid]", ".card-wrap",
    "[data-test-id='pin']", "[data-test-id='pinWrapper']", "[data-grid-item]",
    "[data-e2e='recommend-list-item-container']", "[data-e2e='feed-video']", "[data-e2e='feed-active-video']",
    "shreddit-post", "[data-testid='post-container']", "section.note-item", ".video-card",
    "ytd-rich-item-renderer", "ytd-video-renderer", ".bili-video-card", ".feed-shared-update-v2"
  ].join(",");
  let video;
  if (src) {
    const matches = [...document.querySelectorAll("video")].filter(v => v.currentSrc === src || v.src === src);
    video = matches.length === 1 ? matches[0] : matches.find(v => v.matches(":hover"));
  } else {
    const hovered = [...document.querySelectorAll(":hover")].at(-1);
    const card = hovered?.closest(selector);
    const matches = card?.querySelectorAll("video");
    video = hovered?.closest("video") || (matches?.length === 1 ? matches[0] : null);
  }
  if (!video) return [];
  const wrapper = video.closest("a[href]");
  if (wrapper?.href) return [wrapper.href];
  const card = video.closest(selector);
  if (!card) return [];
  const permalink = card.getAttribute("permalink");
  if (permalink?.startsWith("/")) return [new URL(permalink, location.origin).href];
  const links = [...card.querySelectorAll("a[href]")].filter(a => a.closest(selector) === card);
  const time = links.filter(a => a.querySelector("time") || a.hasAttribute("date") || a.hasAttribute("data-time"));
  return [...new Set([...time, ...links].map(a => a.href).filter(Boolean))].slice(0, 48);
}

// A Weibo media object (fid) is different from the numeric post id (mid).
// Keep both as strings. Converting these 16+ digit IDs to Number loses bits.
const fidPattern = /^\d+:(?:[\da-f]{32}|\d{16,})$/i;
function weiboPost(u) {
  const {hostname: host, pathname: path, searchParams: query} = u;
  if (!/(^|\.)weibo\.(?:com|cn)$/.test(host)) return null;
  const mid = query.get("layerid") || (/^\/(?:status|detail|show|tv|s\/video\/index)\/?$/.test(path) && query.get("mid"));
  if (/^\d{14,22}$/.test(mid || "")) return new URL("https://m.weibo.cn/detail/" + mid);
  const tv = path.match(/^\/(?:tv\/)?show\/([^/]+)\/?$/);
  const fid = (tv?.[1] || query.get("fid") || query.get("object_id") || query.get("oid") || "").replace(/%3a/i, ":");
  if (fidPattern.test(fid)) {
    if (/^(?:www\.)?weibo\.com$/.test(host) && path.startsWith("/tv/show/" + fid)) return u;
    if (host === "video.weibo.com" && /^\/show\/?$/.test(path) && u.search.includes("fid=" + fid)) return u;
    return new URL("https://weibo.com/tv/show/" + fid);
  }
  const desktop = path.match(/^\/(\d+)\/([a-zA-Z0-9]+)\/?$/);
  if (desktop && !/^(?:home|profile|album|photos?|videos?|fans|follow|followers|likes?|fav|article|about)$/i.test(desktop[2])) {
    if (/^(?:www\.)?weibo\.com$/.test(host)) return u;
    return new URL("https://weibo.com/" + desktop[1] + "/" + desktop[2]);
  }
  const mobile = path.match(/^\/(?:detail|status|statuses|comment)\/([\da-zA-Z]+)\/?$/);
  if (mobile) {
    if (host === "m.weibo.cn" && /^\/(?:detail|status)\//.test(path)) return u;
    return new URL("https://m.weibo.cn/detail/" + mobile[1]);
  }
  return null;
}

function weiboMedia(raw) {
  const u = webURL(raw);
  if (!u) return null;
  if (!site(u) || /\.(?:mp4|m4v|webm|mov|m3u8|mpd)$/i.test(u.pathname)) return u.href;
  return null;
}

async function resolveWeibo(info, page, lookup) {
  const explicit = info.mediaType === "video" || (!info.mediaType && /^(blob:)|\.(mp4|m3u8|m4v|webm|mov|mpd)([?#]|$)/i.test(info.srcUrl || ""));
  const src = explicit ? info.srcUrl || "" : "";
  // A toolbar click on a standalone post or player should keep its exact target.
  if (isClip(page) && !explicit) return page.href;
  // A profile link or avatar does not identify the player elsewhere on a feed.
  if ((info.linkUrl || info.mediaType === "image") && !explicit) return page.href;
  const opts = {
    src, frame: webURL(info.frameUrl)?.href || "",
    toolbar: !info.menuItemId && !info.pageUrl && !explicit,
    embedded: Number.isInteger(info.frameId) && info.frameId > 0
  };
  let result;
  try { result = await lookup(src, opts); } catch { /* User denied page access. */ }
  const groups = Array.isArray(result) ? [result] : result?.groups || [];
  for (const group of groups) {
    const unique = new Map();
    for (const raw of group) {
      const candidate = normalized(webURL(raw));
      if (site(candidate) !== "weibo" || candidate.hostname === "t.cn" || !isClip(candidate)) continue;
      const key = candidate.searchParams.get("fid") || candidate.pathname.replace(/\/$/, "").split("/").pop();
      if (!unique.has(key)) unique.set(key, candidate.href);
    }
    if (unique.size === 1) return unique.values().next().value;
    if (unique.size > 1) break;
  }
  if (isClip(page) && !result?.multi) return page.href;
  // A non-post page is an intentional handoff to the native input UI.
  return weiboMedia(src) || weiboMedia(result?.media) || page.href;
}

// On-demand API bridge shared by Chrome and Safari. No scripts run before
// the menu or toolbar action. A failed frame lookup must not pick another post.
export async function resolveBrowserTarget(api, info, tab) {
  const tabId = tab.id;
  async function run(func, args = [], frameId = 0) {
    try {
      const target = frameId > 0 ? {tabId, frameIds: [frameId]} : {tabId};
      const results = await api.scripting.executeScript({target, func, args});
      return results?.[0]?.result;
    } catch { return undefined; }
  }
  if (!info.pageUrl && !tab.url) {
    let url = await run(() => location.href);
    if (!url) {
      try { url = (await api.tabs.get(tabId)).url; } catch { /* No temporary access. */ }
    }
    tab = {...tab, url};
  }
  return resolveTarget(info, tab, async (src, opts) => {
    if (!opts) return await run(nearbyLinks, [src]) || [];
    if (opts.embedded) {
      const frame = await run(weiboContext, [opts], info.frameId);
      if (frame?.groups?.length || frame?.media) return frame;
      if (!opts.frame) return null;
      return run(weiboContext, [{...opts, parentOnly: true}]);
    }
    return run(weiboContext, [opts]);
  });
}

// Serialized in the page's isolated world. Use the selected player's own
// elements and visible state only. Don't inspect app internals or page storage.
export function weiboContext({src, toolbar, frame, embedded, parentOnly}) {
  const cardSelector = [
    "article", "[role='article']", "[data-mid]", "[mid]", ".card-wrap",
    ".WB_feed_detail", "[action-type='feed_list_item']", "[class*='Feed_body']"
  ].join(",");
  const list = (root, selector) => [...root.querySelectorAll(selector)];
  const absolute = raw => {
    if (!raw) return "";
    try { return new URL(raw, location.href).href; } catch { return ""; }
  };
  const srcList = v => [...new Set([v.currentSrc, v.src, ...list(v, "source[src]").map(s => s.src)].filter(Boolean))];
  const visible = v => {
    const box = v.getBoundingClientRect();
    if (box.width < 30 || box.height < 22 || box.right <= 0 || box.bottom <= 0 ||
        box.left >= innerWidth || box.top >= innerHeight) return false;
    const style = getComputedStyle(v);
    return style.display !== "none" && style.visibility !== "hidden" && style.opacity !== "0";
  };
  const one = candidates => candidates.length === 1 ? candidates[0] : null;
  const hovered = toolbar ? null : list(document, ":hover").at(-1);
  const hoverCard = hovered?.closest(cardSelector);
  const videos = list(document, "video");
  const frames = list(document, "iframe[src]");
  let player;
  if (parentOnly) {
    player = one(frames.filter(f => f.src === frame));
    if (!player) return null;
  } else if (src) {
    const matches = videos.filter(v => srcList(v).some(uri => uri.split("#")[0] === src.split("#")[0]));
    player = one(matches) || one(matches.filter(v => v === hovered?.closest("video"))) ||
      (hoverCard && one(matches.filter(v => v.closest(cardSelector) === hoverCard)));
    if (!player) return null;
  } else {
    const focused = document.pictureInPictureElement || document.fullscreenElement || document.webkitFullscreenElement;
    const pointed = hovered?.closest("video,iframe");
    player = pointed || (hoverCard && one(list(hoverCard, "video"))) ||
      (focused && (focused.matches("video") ? focused : one(list(focused, "video"))));
    if (!player && hoverCard && list(hoverCard, "video").length > 1) return null;
    if (!player && !hoverCard) {
      const onScreen = videos.filter(visible);
      const playing = onScreen.filter(v => !v.paused && !v.ended && v.readyState >= 2);
      const tvFrames = frames.filter(f => /^(?:https?:\/\/)(?:[\w-]+\.)?weibo\.(?:cn|com)\/(?:tv\/show|show|s\/video)/i.test(f.src) && visible(f));
      player = one(playing) || one([...onScreen, ...tvFrames]);
    }
  }

  const groups = [];
  const add = raw => {
    const urls = [...new Set(raw.map(absolute).filter(Boolean))];
    if (urls.length) groups.push(urls);
  };
  if (embedded && !parentOnly) add([location.href]);
  if (!player && !hoverCard) return groups.length ? {groups} : null;
  if (player?.matches("iframe")) add([player.src]);
  const sources = player && !player.matches("iframe") ? srcList(player) : [];
  const media = sources.find(x => /^https?:\/\//i.test(x)) || "";
  const card = player ? player.closest(cardSelector) : hoverCard;
  const wrapper = player?.closest("a[href]");
  add([wrapper?.href]);

  // Prefer object IDs attached directly to this player, including a video CDN
  // URL's fid. A post may contain several different media objects.
  const tv = raw => {
    const fid = raw?.replace(/%3a/i, ":");
    return /^\d+:(?:[a-f\d]{32}|\d{16,})$/i.test(fid || "") ? "https://weibo.com/tv/show/" + fid : "";
  };
  const ids = [];
  for (let node = player, depth = 0; node && depth < 12; node = node.parentElement, depth++) {
    for (const attr of ["data-fid", "fid", "data-object-id", "object_id", "data-oid"]) {
      ids.push(tv(node.getAttribute(attr)));
    }
    if (node === card) break;
  }
  for (const value of sources) {
    try {
      const query = new URL(value).searchParams;
      for (const key of ["fid", "object_id", "oid"]) ids.push(tv(query.get(key)));
    } catch { /* No address in this source. */ }
  }
  add(ids);
  if (!card) return {groups, media};
  const multi = list(card, "video").filter(v => v.closest(cardSelector) === card).length > 1;
  if (multi) return {groups, media, multi};

  // A quoted post has its own card. Keep neighboring and quoted links out.
  const links = list(card, "a[href]").filter(a => a.closest(cardSelector) === card);
  const time = links.filter(a => a.querySelector("time") || a.matches("[date],[data-time],[class*='time'],[class*='Time'],[node-type='feed_list_item_date']"));
  add(links.map(a => a.href).filter(href => /\/(?:tv\/show\/|show\/?\?.*fid=|s\/video\/index\?.*object_id=)/i.test(href)));
  add(time.map(a => a.href));
  const mid = card.getAttribute("mid") || card.getAttribute("data-mid");
  if (/^\d{14,22}$/.test(mid || "")) add(["https://m.weibo.cn/detail/" + mid]);
  add(links.slice(0, 48).map(a => a.href));
  return {groups, media};
}
