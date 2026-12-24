// B-Side player page: YouTube Music's player without YouTube Music's UI.
//
// The web view holds an empty local document that was given the
// music.youtube.com origin (see PlayerController.loadHome). Nothing on it
// creates a player, so this script does:
//   1. fetches the real home page as text and reads the player configuration
//      (`ytcfg`) out of it,
//   2. loads the player script that configuration names,
//   3. creates a player with `yt.player.Application.create`.
// Google's player still does all the stream work; this only replaces the UI
// code that would have called it. The track queue and the playlist list come
// from the internal data API the YouTube Music UI uses.
//
// None of this is a documented API. Every name that may change is in the
// ADJUST HERE block.
(function () {
  'use strict';
  if (window.__bside || window.top !== window) return;

  // ---- ADJUST HERE ---------------------------------------------------------
  const HOST = 'music.youtube.com';
  const CONTEXT_ID = 'WEB_PLAYER_CONTEXT_CONFIG_ID_MUSIC_WATCH'; // key in ytcfg WEB_PLAYER_CONTEXT_CONFIGS
  const CONFIG_URL = '/';               // page whose HTML carries `ytcfg.set({...})`
  const CONFIG_CALL = 'ytcfg.set(';
  // The queue comes from the same internal endpoint the YouTube Music UI uses.
  const QUEUE_ENDPOINT = '/youtubei/v1/next?prettyPrint=false';
  const QUEUE_ITEM = 'playlistPanelVideoRenderer'; // response objects that carry a videoId
  // A track that exists both as a song and as a music video arrives wrapped:
  // { primaryRenderer: {item}, counterpart: [{ counterpartRenderer: {item} }] }
  const QUEUE_WRAPPER = 'playlistPanelVideoWrapperRenderer';
  const TYPE_KEY = 'musicVideoType';    // somewhere inside each item
  const AUDIO_TYPE = 'MUSIC_VIDEO_TYPE_ATV';
  const LOWEST_QUALITY = 'tiny';        // 144p, for videos that have no song version
  const RADIO_PREFIX = 'RDAMVM';        // playlist ID of the automatic radio for a track
  const SHUFFLE_PARAMS = 'wAEB8gECKAE%3D'; // `params` value that makes the server shuffle a playlist
  const ARTWORK_MIN_WIDTH = 480;        // smallest thumbnail that still looks sharp across the large artwork
  const ROW_ARTWORK_MIN_WIDTH = 96;     // the same for a 36 pt row in a track list
  const CONTINUATION = /"next(?:Radio)?ContinuationData":\{"continuation":"([^"]+)"/; // token for the next page
  const REFILL_THRESHOLD = 3;           // fetch the next page this many tracks before the end
  const UP_NEXT_COUNT = 30;             // tracks after the current one that the Up Next list shows
  const BROWSE_ENDPOINT = '/youtubei/v1/browse?prettyPrint=false';
  const LIBRARY_PLAYLISTS = 'FEmusic_liked_playlists'; // browse ID of the user's playlists
  const LIBRARY_ITEM = 'musicTwoRowItemRenderer';      // one tile in that list
  const PLAYLIST_BROWSE_PREFIX = 'VL';  // a playlist's browse ID is 'VL' + its playlist ID
  const LYRICS_BROWSE = /"browseId":"(MPLYt[^"]*)"/; // in a track's /next response: its lyrics page
  const LYRICS_SHELF = 'musicDescriptionShelfRenderer'; // the lyrics text and its source on that page
  const SEARCH_ENDPOINT = '/youtubei/v1/search?prettyPrint=false';
  const SEARCH_ITEM = 'musicResponsiveListItemRenderer'; // one result row
  const SEARCH_CARD = 'musicCardShelfRenderer';          // the top result, with a few rows of its own
  // `params` that limit a search to one kind, as the YouTube Music UI's chips
  // do. Playlists: YouTube Music's own first, the community's when it has none.
  const SEARCH_FILTERS = {
    all: [''], // no filter: YouTube Music's own mix, its shelves in order
    songs: ['EgWKAQIIAWoMEA4QChADEAQQCRAF'],
    albums: ['EgWKAQIYAWoMEA4QChADEAQQCRAF'],
    playlists: ['EgeKAQQoADgBagwQDhAKEAMQBBAJEAU=', 'EgeKAQQoAEABagwQDhAKEAMQBBAJEAU='],
    artists: ['EgWKAQIgAWoMEA4QChADEAQQCRAF'],
  };
  // Pages behind an artist's or an album's name: browse IDs start with these.
  const ARTIST_PREFIX = 'UC';
  const ALBUM_PREFIX = 'MPREb';
  const PAGE_TYPE = 'pageType';         // in a navigation endpoint: MUSIC_PAGE_TYPE_ARTIST, _ALBUM, _PLAYLIST
  const ARTIST_HEADERS = ['musicImmersiveHeaderRenderer', 'musicVisualHeaderRenderer'];
  const ARTIST_SONGS = 'musicShelfRenderer';          // "Top songs" on an artist's page
  const ARTIST_SHELF = 'musicCarouselShelfRenderer';  // albums, singles, playlists, related artists
  const SHELF_ITEM = 'musicTwoRowItemRenderer';
  const COLLECTION_HEADERS = ['musicResponsiveHeaderRenderer', 'musicDetailHeaderRenderer'];
  const ALBUM_PLAYLIST = /"(OLAK5uy_[^"]+)"/;         // the playlist that plays an album
  const ARTIST_PHOTO_MIN_WIDTH = 192;
  const ACCOUNT_ENDPOINT = '/youtubei/v1/account/account_menu?prettyPrint=false';
  const LIKE_ENDPOINT = '/youtubei/v1/like/like?prettyPrint=false';
  const UNLIKE_ENDPOINT = '/youtubei/v1/like/removelike?prettyPrint=false';
  const CREATE_PLAYLIST_ENDPOINT = '/youtubei/v1/playlist/create?prettyPrint=false';
  const EDIT_PLAYLIST_ENDPOINT = '/youtubei/v1/browse/edit_playlist?prettyPrint=false';
  const DELETE_PLAYLIST_ENDPOINT = '/youtubei/v1/playlist/delete?prettyPrint=false';
  const ADD_TO_PLAYLIST_ENDPOINT = '/youtubei/v1/playlist/get_add_to_playlist?prettyPrint=false';
  // YouTube's own web client: asked as YouTube Music, the Save dialog does
  // not say which playlists hold the track; asked as YouTube, it does.
  const WEB_CLIENT = { clientName: 'WEB', clientVersion: '2.20260928.00.00' };
  const REMOVE_ACTION = 'ACTION_REMOVE_VIDEO';
  const LIKE_KEY = 'likeStatus';        // inside a queue item: 'LIKE' or 'INDIFFERENT'
  const LIKED = 'LIKE';
  const LIKED_PLAYLIST = 'LM';         // Liked Music: everything in it is liked
  const ACCOUNT_HEADER = 'activeAccountHeaderRenderer'; // carries accountName, channelHandle, accountPhoto (no email)
  const AVATAR_MIN_WIDTH = 64;
  const AUTH_COOKIES = ['SAPISID', '__Secure-3PAPISID'];
  const RESTART_THRESHOLD_S = 3;        // Previous restarts the track after this many seconds
  const PLAYER_ELEMENT = '#movie_player';
  const PLAYER_SIZE = 'width:320px;height:180px';
  const AD_CLASS = 'ad-showing';
  // The player's own "1 of 2" over a run of ads; the numbers are read, the
  // words are in the user's language.
  const AD_COUNT_SELECTOR = '.ytp-ad-pod-index, .ytp-ad-simple-ad-badge';
  const REPORT_INTERVAL_MS = 5000;
  const BOOT_TIMEOUT_MS = 20000;
  const MEDIA_EVENTS = ['play', 'playing', 'pause', 'waiting', 'seeked', 'ended', 'durationchange', 'loadedmetadata', 'emptied'];
  const STALL_LOG_MS = 1000;           // a wait for data this long is written to the log
  const AIRPLAY_WAIT_MS = 15000;       // for a track to load before the AirPlay list can open
  const CUE_SLACK_S = 0.3;             // a track made ready may wait this far from its start
  const ENDED = 0, PLAYING = 1, BUFFERING = 3; // getPlayerState() values
  // --------------------------------------------------------------------------

  if (location.hostname !== HOST) return;
  const config = window.__bsideConfig || {};
  let player = null;
  let queue = [];        // [{ id, versions: [ids], audio, title, artist, artwork }]
  let queueIndex = -1;
  let announcedFor = ''; // track whose version and quality were already logged
  let lastQueueBytes = 0;
  let queueContinuation = null;
  let queueListId = '';  // the playlist the queue came from, '' for a radio
  let refilling = false;
  let volume = 100;      // 0 to 100, set by the app
  let repeat = 'off';    // 'off', 'all' (the queue again from the top) or 'one' (this track again), set by the app

  function post(message) {
    try { window.webkit.messageHandlers.bside.postMessage(message); } catch (e) {}
  }

  function event(kind, detail) {
    post({ type: 'event', kind: kind, detail: String(detail || '') });
  }

  // Once per track: say what is really being decoded.
  function announce(videoId) {
    const track = queue[queueIndex];
    if (!videoId || videoId === announcedFor || !track || track.id !== videoId) return;
    if (player.getPlayerState() !== PLAYING) return;
    announcedFor = videoId;
    event('version', videoId + (track.audio ? ' song' : ' video at quality ' + player.getPlaybackQuality()) + ', volume ' + player.getVolume());
  }

  // How long the ad that plays still runs, and its place in a run of ads.
  // The player's own times are the track's even then; the video element
  // plays the ad itself, so its times are the ad's. -1 and 0 when unknown.
  let adLogged = false;
  function adState() {
    const ad = { on: player.classList.contains(AD_CLASS), left: -1, index: 0, count: 0 };
    if (!ad.on) { adLogged = false; return ad; }
    const video = player.querySelector('video');
    if (video && isFinite(video.duration) && video.duration > 0) ad.left = Math.max(0, video.duration - video.currentTime);
    const badge = player.querySelector(AD_COUNT_SELECTOR);
    const numbers = badge && (badge.textContent || '').match(/(\d+)\D+(\d+)/);
    if (numbers) { ad.index = Number(numbers[1]); ad.count = Number(numbers[2]); }
    if (!adLogged && ad.left >= 0) {
      adLogged = true;
      event('ad', Math.round(ad.left) + ' s left, ' + (ad.count ? ad.index + ' of ' + ad.count : 'no count')
        + ', player says ' + Math.round(player.getCurrentTime() || 0) + ' of ' + Math.round(player.getDuration() || 0) + ' s');
    }
    return ad;
  }

  function report() {
    if (!player) return;
    const ad = adState();
    checkAirPlay();
    const data = player.getVideoData() || {};
    announce(data.video_id);
    const state = player.getPlayerState();
    const duration = player.getDuration();
    // The queue knows the track's real title, artist and square artwork; the
    // player only knows the video's.
    const entry = queue[queueIndex];
    const known = entry && entry.id === data.video_id ? entry : {};
    post({
      type: 'state',
      title: known.title || data.title || '',
      artist: known.artist || data.author || '',
      artwork: known.artwork || (data.video_id ? 'https://i.ytimg.com/vi/' + data.video_id + '/hqdefault.jpg' : ''),
      videoId: data.video_id || '',
      queueIndex: queueIndex,
      queueCount: queue.length,
      // With repeat all, the first track follows the last, so there is always a next.
      queueHasMore: !!queueContinuation || (repeat === 'all' && queue.length > 0),
      like: known.like || '',
      artistId: known.artistId || '',
      albumId: known.albumId || '',
      position: cue ? cue.start : player.getCurrentTime() || 0,
      duration: isFinite(duration) ? duration : 0,
      // A track that is only being made ready counts as paused.
      // A track on its way in is not a pause: between two tracks the
      // player is "unstarted" for a moment, and the app would flash Play.
      playing: !cue && (state === PLAYING || state === BUFFERING || starting),
      buffering: !cue && (state === BUFFERING || (starting && state !== PLAYING)), // playing, but waiting for data
      ad: ad.on,
      adLeft: ad.left,
      adIndex: ad.index,
      adCount: ad.count,
    });
  }

  function createPlayer(context) {
    const create = window.yt && yt.player && yt.player.Application && yt.player.Application.create;
    if (!create) return event('error', 'boot: yt.player.Application.create not found');

    const host = document.createElement('div');
    host.id = 'bside-player';
    host.style.cssText = PLAYER_SIZE;
    document.body.appendChild(host);
    create(host, { args: {} }, context);

    const started = Date.now();
    const timer = setInterval(function () {
      const candidate = document.querySelector(PLAYER_ELEMENT);
      if (candidate && typeof candidate.loadVideoById === 'function') {
        clearInterval(timer);
        player = candidate;
        if (config.muted) player.mute();
        player.setVolume(volume);
        player.addEventListener('onError', function (code) { starting = false; event('error', 'player error ' + code); });
        // Said at once: the app shows "waiting for data" from these.
        player.addEventListener('onStateChange', function (state) {
          // The track asked for, not the last moment of the one before it.
          const entry = queue[queueIndex];
          const now = (player.getVideoData() || {}).video_id;
          if (state === PLAYING && (!entry || entry.versions.indexOf(now) !== -1)) starting = false;
          if (state === ENDED) advance(); else report();
        });
        event('ready', 'player');
      } else if (Date.now() - started > BOOT_TIMEOUT_MS) {
        clearInterval(timer);
        event('error', 'boot: player element did not appear');
      }
    }, 100);
  }

  function contextFromPage() {
    const contexts = window.ytcfg && ytcfg.get && ytcfg.get('WEB_PLAYER_CONTEXT_CONFIGS');
    return contexts && contexts[CONTEXT_ID];
  }

  // Index of the brace that closes the JSON object starting at `start`, or -1.
  function endOfObject(text, start) {
    let depth = 0, inString = false;
    for (let i = start; i < text.length; i++) {
      const c = text[i];
      if (inString) {
        if (c === '\\') i++;
        else if (c === '"') inString = false;
      } else if (c === '"') inString = true;
      else if (c === '{') depth++;
      else if (c === '}' && --depth === 0) return i;
    }
    return -1;
  }

  // Rebuilds `ytcfg` from the configuration in the home page's HTML.
  async function loadConfig() {
    const response = await fetch(CONFIG_URL, { credentials: 'include' });
    const html = await response.text();
    const data = {};
    let index = 0;
    while ((index = html.indexOf(CONFIG_CALL, index)) !== -1) {
      index += CONFIG_CALL.length;
      const end = html[index] === '{' ? endOfObject(html, index) : -1;
      if (end < 0) continue;
      try { Object.assign(data, JSON.parse(html.slice(index, end + 1))); } catch (e) {}
    }
    if (!data.WEB_PLAYER_CONTEXT_CONFIGS) throw new Error('no player config in ' + CONFIG_URL + ' (HTTP ' + response.status + ')');
    window.ytcfg = {
      data_: data,
      get: function (key, fallback) { return key in data ? data[key] : fallback; },
      set: function (key, value) { if (typeof key === 'object') Object.assign(data, key); else data[key] = value; },
    };
    window.yt = window.yt || {};
    window.yt.config_ = data;
    event('config', 'signed in: ' + !!data.LOGGED_IN + ', client ' + data.INNERTUBE_CLIENT_NAME + ' ' + data.INNERTUBE_CLIENT_VERSION);
    post({ type: 'account', signedIn: !!data.LOGGED_IN, name: '', handle: '', photo: '' });
    if (data.LOGGED_IN) accountName().catch(function () {}); // the name is a nicety
  }

  async function accountName() {
    const text = await api(ACCOUNT_ENDPOINT, {});
    cut(text, [ACCOUNT_HEADER], function (key, node) {
      const name = find(node.accountName, 'text') || '';
      const handle = find(node.channelHandle, 'text') || '';
      const photo = thumbnail(node.accountPhoto, AVATAR_MIN_WIDTH);
      if (name || handle) post({ type: 'account', signedIn: true, name: name, handle: handle, photo: photo });
    });
  }

  async function boot() {
    await loadConfig();
    const context = contextFromPage();
    if (!context || !context.jsUrl) return event('error', 'boot: no player config in ytcfg');

    const script = document.createElement('script');
    script.onload = function () {
      try { createPlayer(context); } catch (e) { event('error', 'boot: ' + e); }
    };
    script.onerror = function () { event('error', 'boot: could not load ' + context.jsUrl); };
    script.src = context.jsUrl;
    document.head.appendChild(script);
  }

  // The header the YouTube Music UI sends so the server treats the request as
  // signed in. Without it only public playlists load.
  async function authHeaders() {
    const headers = { 'Content-Type': 'application/json' };
    const cookies = Object.fromEntries(document.cookie.split('; ').map(function (pair) {
      const split = pair.indexOf('=');
      return [pair.slice(0, split), pair.slice(split + 1)];
    }));
    const secret = AUTH_COOKIES.map(function (name) { return cookies[name]; }).find(Boolean);
    if (!secret) return headers;
    const timestamp = Math.floor(Date.now() / 1000);
    const input = new TextEncoder().encode(timestamp + ' ' + secret + ' ' + location.origin);
    const digest = Array.from(new Uint8Array(await crypto.subtle.digest('SHA-1', input)));
    const hex = digest.map(function (byte) { return byte.toString(16).padStart(2, '0'); }).join('');
    headers['Authorization'] = 'SAPISIDHASH ' + timestamp + '_' + hex;
    headers['X-Origin'] = location.origin;
    headers['X-Goog-AuthUser'] = String(ytcfg.get('SESSION_INDEX', '0'));
    return headers;
  }

  async function api(endpoint, body) {
    const response = await fetch(endpoint, {
      method: 'POST', credentials: 'include', headers: await authHeaders(),
      body: JSON.stringify(Object.assign({ context: ytcfg.get('INNERTUBE_CONTEXT') }, body)),
    });
    if (!response.ok) throw new Error(endpoint.split('?')[0] + ' failed: HTTP ' + response.status);
    return response.text();
  }

  // Responses are several hundred KB of JSON, nearly all of it UI data.
  // Parsing one whole costs about 20 MB of heap, so only the objects stored
  // under `keys` are cut out of the text and parsed.
  function cut(text, keys, visit) {
    const markers = keys.map(function (key) { return '"' + key + '":'; });
    let index = 0;
    for (;;) {
      let at = -1, which = -1;
      markers.forEach(function (marker, i) {
        const found = text.indexOf(marker, index);
        if (found !== -1 && (at === -1 || found < at)) { at = found; which = i; }
      });
      if (at === -1) return;
      const start = at + markers[which].length;
      const end = text[start] === '{' ? endOfObject(text, start) : -1;
      if (end < 0) { index = start; continue; }
      visit(keys[which], JSON.parse(text.slice(start, end + 1)));
      index = end + 1;
    }
  }

  // One page of a playlist's or a radio's tracks, in play order.
  async function fetchQueue(body) {
    const text = await api(QUEUE_ENDPOINT, body);
    const tracks = [];
    cut(text, [QUEUE_WRAPPER, QUEUE_ITEM], function (key, node) {
      tracks.push(key === QUEUE_WRAPPER ? track(versionsOf(node)) : track([node]));
    });
    const more = text.match(CONTINUATION);
    lastQueueBytes = text.length;
    return { tracks: tracks.filter(Boolean), continuation: more ? more[1] : null };
  }

  function versionsOf(wrapper) {
    const renderers = [wrapper.primaryRenderer].concat(
      (wrapper.counterpart || []).map(function (entry) { return entry.counterpartRenderer; }));
    return renderers.map(function (renderer) { return renderer && renderer[QUEUE_ITEM]; });
  }

  function find(node, key) {
    if (!node || typeof node !== 'object') return undefined;
    if (key in node) return node[key];
    for (const child of Object.values(node)) {
      const found = find(child, key);
      if (found !== undefined) return found;
    }
    return undefined;
  }

  // Picks which version of a track to play: the song when audio-only is on
  // and a song version exists, otherwise the one the server listed first.
  function track(items) {
    const versions = items.filter(function (item) { return item && item.videoId; });
    if (!versions.length) return null;
    const song = versions.find(function (item) { return find(item, TYPE_KEY) === AUDIO_TYPE; });
    const chosen = (config.audioOnly && song) || versions[0];
    // The version the playlist holds, and its place there, for removing it.
    const held = versions.find(function (item) { return item.playlistSetVideoId; });
    return {
      id: chosen.videoId,
      versions: versions.map(function (item) { return item.videoId; }),
      audio: chosen === song,
      title: find(chosen.title, 'text') || '',
      artist: find(chosen.shortBylineText, 'text') || find(chosen.longBylineText, 'text') || '',
      artwork: thumbnail(chosen.thumbnail),
      thumb: thumbnail(chosen.thumbnail, ROW_ARTWORK_MIN_WIDTH),
      length: find(chosen.lengthText, 'text') || '',
      // A like belongs to the track, whichever version got it: a liked video
      // plays as its song version with audio only on.
      like: versions.some(function (item) { return find(item, LIKE_KEY) === LIKED; })
        ? LIKED : (find(chosen, LIKE_KEY) || ''), // '' when the item does not say
      artistId: linked(chosen.longBylineText, ARTIST_PREFIX),
      albumId: linked(chosen.longBylineText, ALBUM_PREFIX),
      setId: held ? held.playlistSetVideoId : '',
      // YouTube Music offers "Remove from playlist" only on the owner's.
      removable: !!held && JSON.stringify(held).indexOf(REMOVE_ACTION) !== -1,
      heldId: held ? held.videoId : '',
    };
  }

  // The browse ID behind a name in a line of text ("Artist • Album • 2008"),
  // the first that starts with `prefix`.
  function linked(text, prefix) {
    const runs = (text && text.runs) || [];
    for (const run of runs) {
      const id = find(run.navigationEndpoint, 'browseId');
      if (id && id.indexOf(prefix) === 0) return id;
    }
    return '';
  }

  function joined(text) {
    return ((text && text.runs) || []).map(function (run) { return run.text; }).join('');
  }

  // The smallest thumbnail that is wide enough, or the largest there is.
  function thumbnail(node, minWidth) {
    const list = (find(node, 'thumbnails') || []).slice().sort(function (a, b) { return a.width - b.width; });
    const fit = list.find(function (item) { return item.width >= (minWidth || ARTWORK_MIN_WIDTH); }) || list[list.length - 1];
    return fit ? fit.url : '';
  }

  function describe(tracks, source) {
    const songs = tracks.filter(function (entry) { return entry.audio; }).length;
    const liked = tracks.filter(function (entry) { return entry.like === LIKED; }).length;
    const unknown = tracks.filter(function (entry) { return !entry.like; }).length;
    return tracks.length + ' tracks from ' + source + ': ' + songs + ' songs, ' + (tracks.length - songs)
      + ' videos, ' + liked + ' liked, ' + unknown + ' like unknown, '
      + (queueContinuation ? 'more available' : 'complete')
      + ' (response ' + Math.round(lastQueueBytes / 1024) + ' KB)';
  }

  // Everything in Liked Music is liked, whether or not each item says so.
  function markLiked(tracks, listId) {
    if (listId !== LIKED_PLAYLIST) return tracks;
    tracks.forEach(function (entry) { if (!entry.like) entry.like = LIKED; });
    return tracks;
  }

  function setQueue(page, source) {
    queue = page.tracks;
    queueContinuation = page.continuation;
    event('queue', describe(queue, source));
  }

  // Playlists arrive about 50 tracks at a time. The next page is fetched when
  // playback gets close to the end of what is loaded.
  async function refill() {
    const token = queueContinuation;
    if (!token || refilling) return;
    refilling = true;
    try {
      const page = await fetchQueue({ continuation: token });
      if (queueContinuation !== token) return; // a different queue was loaded meanwhile
      queue = queue.concat(markLiked(page.tracks, queueListId));
      queueContinuation = page.tracks.length ? page.continuation : null;
      event('queue', describe(queue, 'next page'));
      postQueue();
    } catch (e) {
      event('error', 'queue refill: ' + e);
    } finally {
      refilling = false;
    }
  }

  // What plays after the current track, for the Up Next list in the app:
  // sent whenever the place in the queue or the queue itself changes.
  function postQueue() {
    const from = queueIndex + 1;
    post({
      type: 'upNext',
      items: queue.slice(from, from + UP_NEXT_COUNT).map(function (entry, offset) {
        return { index: from + offset, videoId: entry.id, title: entry.title || '', artist: entry.artist || '',
                 artwork: entry.thumb || '', like: entry.like || '', artistId: entry.artistId || '',
                 albumId: entry.albumId || '', length: entry.length || '' };
      }),
    });
  }

  // From the Up Next list. The place is checked against the track: the
  // list in the app may be a moment behind the queue.
  function playQueued(index, videoId) {
    if (!queue[index] || queue[index].id !== videoId) return event('error', 'queue: the queue changed');
    playAt(index, 0);
  }

  function removeQueued(index, videoId) {
    if (index <= queueIndex || !queue[index] || queue[index].id !== videoId) return event('error', 'queue: the queue changed');
    queue.splice(index, 1);
    event('queue', 'removed ' + videoId + ', ' + (queue.length - queueIndex - 1) + ' after this track');
    postQueue();
    report();
  }

  // From a drag in the Up Next list: the track goes to place `to` of the
  // queue, after the current one. Checked as removeQueued is.
  function moveQueued(index, videoId, to) {
    if (index <= queueIndex || !queue[index] || queue[index].id !== videoId) return event('error', 'queue: the queue changed');
    to = Math.max(queueIndex + 1, Math.min(to, queue.length - 1));
    if (to === index) return;
    const entry = queue.splice(index, 1)[0];
    queue.splice(to, 0, entry);
    event('queue', 'moved ' + videoId + ' from ' + index + ' to ' + to);
    postQueue();
    report();
  }

  // Puts a track right after the current one. Its radio's first item is
  // the track itself, with its title, artwork and song version; without
  // that, the title and artist the app's list had.
  async function playNext(videoId, title, artist) {
    if (queueIndex < 0) return event('error', 'play next: nothing plays');
    let entry = null;
    try {
      const page = await fetchQueue({ videoId: videoId, playlistId: RADIO_PREFIX + videoId });
      entry = page.tracks.find(function (item) { return item.versions.indexOf(videoId) !== -1; }) || null;
    } catch (e) {
      event('error', 'play next: ' + e);
    }
    if (!entry) entry = { id: videoId, versions: [videoId], audio: false, title: title, artist: artist };
    queue.splice(queueIndex + 1, 0, entry);
    event('queue', 'next is ' + videoId + (entry.audio ? ' (song)' : ''));
    postQueue();
    report();
  }

  // At the end of a track: the same one again, the next, or the first after
  // the last.
  function advance() {
    if (repeat === 'one') return playAt(queueIndex, 0);
    if (!playAt(queueIndex + 1) && repeat === 'all') playAt(0, 0);
  }

  // A track loaded only to wait for Play: it is started without sound and
  // paused as soon as it plays, so Play has nothing left to load.
  let cue = null; // { id, since, start, held }

  function endCue() {
    if (!cue) return;
    cue = null;
    if (!config.muted) player.unMute();
  }

  // On every sign that the media moves while a track only waits: it is
  // paused, again if the first pause did not hold, and put back at its
  // start. The sound stays off until Play (endCue).
  function holdCue() {
    if (!cue) return;
    const video = player.querySelector('video');
    if (!video) return;
    if (!video.paused) {
      player.pauseVideo();
      if (!video.paused) video.pause(); // the player was not started in its own eyes yet
      if (cue.held) event('cued', cue.id + ' paused again at ' + video.currentTime.toFixed(2) + ' s');
    }
    // Within a moment of its start it stays: going back would only make
    // the player fetch the start again.
    if (Math.abs(video.currentTime - cue.start) > CUE_SLACK_S) player.seekTo(cue.start, true);
    if (cue.held) return;
    cue.held = true;
    event('cued', cue.id + ' in ' + ((Date.now() - cue.since) / 1000).toFixed(1) + ' s, player state ' + player.getPlayerState()
      + ', ready ' + video.readyState + ', at ' + video.currentTime.toFixed(2) + ' s');
  }

  // A track was asked for and has not played yet.
  let starting = false;

  function playAt(index, startSeconds, asCue) {
    if (!player || index < 0 || index >= queue.length) return false;
    queueIndex = index;
    endCue();
    starting = !asCue;
    if (asCue) {
      cue = { id: queue[index].id, since: Date.now(), start: startSeconds || 0, held: false };
      player.mute();
    }
    player.loadVideoById({ videoId: queue[index].id, startSeconds: startSeconds || 0 });
    player.setVolume(volume); // the player keeps its own idea of the volume across loads; make sure
    // Nothing shows the picture, so a video without a song version is decoded
    // as small as the player allows.
    if (config.audioOnly && !queue[index].audio) player.setPlaybackQualityRange(LOWEST_QUALITY, LOWEST_QUALITY);
    if (index >= queue.length - REFILL_THRESHOLD) refill();
    postQueue();
    return true;
  }

  async function load(kind, id, startSeconds, options) {
    if (!player) return event('error', 'load: player not ready');
    if (kind === 'playlist') {
      const body = { playlistId: id };
      const shuffle = !!(options && options.shuffle);
      if (shuffle) body.params = SHUFFLE_PARAMS;
      const page = await fetchQueue(body);
      if (!page.tracks.length) return event('error', 'load: playlist ' + id + ' is empty or not accessible');
      queueListId = id;
      markLiked(page.tracks, id);
      // Resuming a track: where it is in the list, or before the list when
      // it is not on this page (a shuffled list is in a new order each time).
      const wanted = options && options.videoId;
      if (wanted) {
        let at = page.tracks.findIndex(function (entry) { return entry.versions.indexOf(wanted) !== -1; });
        if (at === -1) {
          const known = options.track || {};
          page.tracks.unshift({ id: wanted, versions: [wanted], audio: false, title: known.title || '',
                                artist: known.artist || '', artwork: known.artwork || '', thumb: known.artwork || '',
                                like: known.like || '', artistId: known.artistId || '', albumId: known.albumId || '' });
          at = 0;
        }
        // Next or Previous pressed on the track before it was loaded.
        const skip = (options && options.skip) || 0;
        const to = Math.min(Math.max(at + skip, 0), page.tracks.length - 1);
        setQueue(page, 'playlist, resuming ' + wanted + ' at track ' + (at + 1) + (skip ? ', skipping to ' + (to + 1) : ''));
        playAt(to, to === at ? startSeconds : 0, !!options.cue);
        return;
      }
      setQueue(page, shuffle ? 'shuffled playlist' : 'playlist');
      const start = (options && options.startIndex) || config.startIndex || 0;
      playAt(Math.min(start, queue.length - 1), 0);
      return;
    }
    // Like YouTube Music with autoplay on: the track, then its radio. The
    // radio is fetched first because it also says whether the track has a
    // song version.
    // Resuming a later track of a radio (a vibe's): the same radio, from
    // where the track is in it, or with the track before it when the
    // radio's first page does not have it.
    const radioOf = (options && options.radioOf) || id;
    let page = { tracks: [], continuation: null };
    try { page = await fetchQueue({ videoId: radioOf, playlistId: RADIO_PREFIX + radioOf }); } catch (e) { event('error', 'radio: ' + e); }
    let at = radioOf === id
      ? (page.tracks.length && page.tracks[0].versions.indexOf(id) !== -1 ? 0 : -1)
      : page.tracks.findIndex(function (entry) { return entry.versions.indexOf(id) !== -1; });
    if (at === -1) {
      const known = (options && options.track) || {};
      page.tracks.unshift({ id: id, versions: [id], audio: false, title: known.title || '',
                            artist: known.artist || '', artwork: known.artwork || '', thumb: known.artwork || '',
                            like: known.like || '', artistId: known.artistId || '', albumId: known.albumId || '' });
      at = 0;
    }
    queueListId = '';
    // Next pressed on the track before it was loaded: the one after it.
    const to = options && options.skip > 0 && at + 1 < page.tracks.length ? at + 1 : at;
    setQueue(page, 'radio' + (radioOf === id ? '' : ' of ' + radioOf + ', at track ' + (at + 1)) + (to !== at ? ', skipping to ' + (to + 1) : ''));
    playAt(to, to === at ? startSeconds : 0, !!(options && options.cue));
  }

  // The tracks of one playlist, for the list in the app window: the same
  // request and order as the queue. Kept, so playing from a track in the
  // list needs no second request and starts exactly there.
  let listing = null; // { id, tracks, continuation, loading }

  async function tracks(id) {
    const page = await fetchQueue({ playlistId: id });
    markLiked(page.tracks, id);
    listing = { id: id, tracks: page.tracks, continuation: page.continuation, loading: false };
    postTracks(page.tracks, false);
  }

  async function moreTracks() {
    if (!listing || !listing.continuation || listing.loading) return;
    const current = listing;
    current.loading = true;
    try {
      const page = await fetchQueue({ continuation: current.continuation });
      if (listing !== current) return; // another playlist was opened meanwhile
      markLiked(page.tracks, current.id);
      current.tracks = current.tracks.concat(page.tracks);
      current.continuation = page.tracks.length ? page.continuation : null;
      postTracks(page.tracks, true);
    } finally {
      current.loading = false;
    }
  }

  function postTracks(items, append) {
    post({
      type: 'tracks', listId: listing.id, append: append, more: !!listing.continuation,
      items: items.map(function (entry) {
        return { videoId: entry.id, title: entry.title, artist: entry.artist, artwork: entry.thumb,
                 like: entry.like || '', artistId: entry.artistId || '', albumId: entry.albumId || '',
                 length: entry.length || '',
                 setVideoId: entry.setId || '', heldVideoId: entry.heldId || '', removable: !!entry.removable };
      }),
    });
    const removable = listing.tracks.filter(function (entry) { return entry.removable; }).length;
    const placed = listing.tracks.filter(function (entry) { return entry.setId; }).length;
    const liked = listing.tracks.filter(function (entry) { return entry.like === LIKED; }).length;
    const linked = listing.tracks.filter(function (entry) { return entry.artistId; }).length;
    event('tracks', listing.tracks.length + ' tracks listed, ' + placed + ' with a place, ' + removable + ' removable, '
      + liked + ' liked, ' + linked + ' with an artist page'
      + (listing.continuation ? ', more available' : ''));
  }

  function playListing(id, index) {
    if (!player) return event('error', 'load: player not ready');
    if (!listing || listing.id !== id || !listing.tracks[index]) return event('error', 'load: the track list changed');
    queue = markLiked(listing.tracks.slice(), id);
    queueListId = id;
    queueContinuation = listing.continuation;
    event('queue', describe(queue, 'playlist from track ' + (index + 1)));
    playAt(index, 0);
  }

  // Plain lyrics, as the web client shows them: the track's /next response
  // names its lyrics page, and that page holds the text and its source.
  // Only asked for when the lyrics are opened. The page's ID goes to the app,
  // which asks for the same page with timings (TimedLyrics.swift).
  async function lyrics(videoId) {
    const next = await api(QUEUE_ENDPOINT, { videoId: videoId });
    const page = next.match(LYRICS_BROWSE);
    let text = '', source = '', bytes = next.length;
    if (page) {
      const response = await api(BROWSE_ENDPOINT, { browseId: page[1] });
      bytes += response.length;
      cut(response, [LYRICS_SHELF], function (key, node) {
        text = ((node.description && node.description.runs) || []).map(function (run) { return run.text; }).join('');
        source = ((node.footer && node.footer.runs) || []).map(function (run) { return run.text; }).join('');
      });
    }
    post({ type: 'lyrics', videoId: videoId, text: text, source: source, page: page ? page[1] : '' });
    event('lyrics', videoId + ': ' + (text ? text.split('\n').length + ' lines' : 'none')
      + ' (' + Math.round(bytes / 1024) + ' KB)');
  }

  // One row of a list on YouTube Music (a search result, an artist's top
  // song, an album's or playlist's track): what it is, its IDs, and its text.
  function listItem(node) {
    const columns = (node.flexColumns || []).map(function (column) {
      return joined(find(column, 'text'));
    });
    const videoId = find(node.playlistItemData, 'videoId') || '';
    const browseId = find(node.navigationEndpoint, 'browseId') || '';
    const pageType = find(node.navigationEndpoint, PAGE_TYPE) || '';
    const playlistId = videoId ? '' : (find(node.overlay, 'playlistId') || '');
    const byline = node.flexColumns && node.flexColumns[1] && find(node.flexColumns[1], 'text');
    let length = node.fixedColumns && joined(find(node.fixedColumns[0], 'text'));
    if (!columns[0] || (!videoId && !playlistId && !browseId)) return null;
    // A search result ends its second line with the length ("Artist • Album
    // • 3:36"); it goes to the end of the row, as in an album.
    let subtitle = columns[1] || '';
    const timed = !length && subtitle.match(/^(.*) • (\d+(?::\d{2})+)$/);
    if (timed) { subtitle = timed[1]; length = timed[2]; }
    return {
      kind: videoId ? 'song' : kindOf(pageType, browseId),
      videoId: videoId,
      playlistId: playlistId,
      browseId: browseId,
      title: columns[0],
      subtitle: subtitle,
      detail: length || '',
      artistId: linked(byline, ARTIST_PREFIX),
      albumId: linked(byline, ALBUM_PREFIX),
      like: find(node.menu, LIKE_KEY) || '', // '' when the row does not say
      artwork: thumbnail(node.thumbnail, ROW_ARTWORK_MIN_WIDTH),
    };
  }

  // A tile in a row of albums, singles, playlists or artists.
  function shelfItem(node) {
    const browseId = find(node.navigationEndpoint, 'browseId') || '';
    const title = joined(node.title);
    if (!title || !browseId) return null; // videos: nothing to open
    return {
      kind: kindOf(find(node.navigationEndpoint, PAGE_TYPE) || '', browseId),
      videoId: '',
      playlistId: find(node.thumbnailOverlay, 'playlistId') || '',
      browseId: browseId,
      title: title,
      subtitle: joined(node.subtitle),
      detail: '',
      artistId: linked(node.subtitle, ARTIST_PREFIX),
      albumId: '',
      artwork: thumbnail(node.thumbnailRenderer, ARTIST_PHOTO_MIN_WIDTH),
    };
  }

  function kindOf(pageType, browseId) {
    if (/ARTIST/.test(pageType) || browseId.indexOf(ARTIST_PREFIX) === 0) return 'artist';
    if (/ALBUM/.test(pageType) || browseId.indexOf(ALBUM_PREFIX) === 0) return 'album';
    return 'playlist';
  }

  // The top result of a search: what it is, then the rows the card holds.
  // An artist's card lists their songs without their name; it is the card's.
  function cardItems(node) {
    const browseId = find(node.title, 'browseId') || '';
    const videoId = find(node.title, 'videoId') || '';
    const title = joined(node.title);
    const items = [];
    let artistId = '';
    if (title && (browseId || videoId)) {
      const top = {
        kind: videoId ? 'song' : kindOf(find(node.title, PAGE_TYPE) || '', browseId),
        videoId: videoId,
        playlistId: '',
        browseId: videoId ? '' : browseId,
        title: title,
        subtitle: joined(node.subtitle),
        detail: '',
        artistId: linked(node.subtitle, ARTIST_PREFIX),
        albumId: linked(node.subtitle, ALBUM_PREFIX),
        like: '',
        artwork: thumbnail(node.thumbnail, ROW_ARTWORK_MIN_WIDTH),
      };
      if (top.kind === 'artist') artistId = browseId;
      items.push(top);
    }
    (node.contents || []).forEach(function (entry) {
      const item = entry[SEARCH_ITEM] && listItem(entry[SEARCH_ITEM]);
      if (!item) return;
      if (artistId && !item.artistId) {
        item.artistId = artistId;
        item.subtitle = item.subtitle ? item.subtitle + ' • ' + title : title;
      }
      items.push(item);
    });
    return items;
  }

  // One kind of result for a search, for the Explore page.
  async function search(query, kind) {
    const filters = SEARCH_FILTERS[kind] || SEARCH_FILTERS.all;
    let items = [], bytes = 0;
    for (const params of filters) {
      const body = { query: query };
      if (params) body.params = params;
      const text = await api(SEARCH_ENDPOINT, body);
      bytes += text.length;
      cut(text, [SEARCH_CARD, SEARCH_ITEM], function (key, node) {
        if (key === SEARCH_CARD) {
          items = items.concat(cardItems(node));
          return;
        }
        const item = listItem(node);
        if (item) items.push(item);
      });
      if (items.length) break;
    }
    post({ type: 'search', query: query, kind: kind, items: items });
    const liked = items.filter(function (item) { return item.like === LIKED; }).length;
    const kinds = {};
    items.forEach(function (item) { kinds[item.kind] = (kinds[item.kind] || 0) + 1; });
    event('search', kind + ': ' + items.length + ' results (' + Object.keys(kinds).map(function (k) { return kinds[k] + ' ' + k; }).join(', ')
      + '), ' + liked + ' liked (' + Math.round(bytes / 1024) + ' KB)');
  }

  // Songs for a query, returned to the caller instead of posted: the vibe
  // maker asks several at once and must not touch the Explore page.
  async function findSongs(query) {
    const text = await api(SEARCH_ENDPOINT, { query: query, params: SEARCH_FILTERS.songs[0] });
    const items = [];
    cut(text, [SEARCH_ITEM], function (key, node) {
      const item = listItem(node);
      if (item && item.videoId) items.push(item);
    });
    return items;
  }

  // An artist's page: name, photo, top songs and the playlist of all their
  // songs, then rows of albums, singles, playlists and related artists.
  async function artist(id) {
    try {
      const text = await api(BROWSE_ENDPOINT, { browseId: id });
      const page = { type: 'artist', id: id, name: '', artwork: '', songsPlaylistId: '', songs: [], shelves: [] };
      cut(text, ARTIST_HEADERS.concat([ARTIST_SONGS, ARTIST_SHELF]), function (key, node) {
        if (ARTIST_HEADERS.indexOf(key) !== -1) {
          page.name = joined(node.title);
          page.artwork = thumbnail(node.thumbnail, ARTIST_PHOTO_MIN_WIDTH);
        } else if (key === ARTIST_SONGS) {
          (node.contents || []).forEach(function (entry) {
            const item = entry[SEARCH_ITEM] && listItem(entry[SEARCH_ITEM]);
            if (item) page.songs.push(item);
          });
          const all = find(node.bottomEndpoint, 'browseId') || '';
          page.songsPlaylistId = all.indexOf(PLAYLIST_BROWSE_PREFIX) === 0 ? all.slice(PLAYLIST_BROWSE_PREFIX.length) : '';
        } else {
          const items = (node.contents || []).map(function (entry) {
            return entry[SHELF_ITEM] && shelfItem(entry[SHELF_ITEM]);
          }).filter(Boolean);
          if (items.length) page.shelves.push({ title: joined(find(node.header, 'title')), items: items });
        }
      });
      post(page);
      event('artist', page.songs.length + ' songs, ' + page.shelves.length + ' rows (' + Math.round(text.length / 1024) + ' KB)');
    } catch (e) {
      post({ type: 'artist', id: id, failed: true });
      event('error', 'artist: ' + e);
    }
  }

  // An album's or a playlist's page: its header and its tracks, and the
  // playlist ID that plays it.
  async function collection(id) {
    try {
      const text = await api(BROWSE_ENDPOINT, { browseId: id });
      const album = id.indexOf(ALBUM_PREFIX) === 0;
      const playlist = album ? text.match(ALBUM_PLAYLIST) : null;
      const page = {
        type: 'collection', id: id, album: album, title: '', subtitle: '', artist: '', artistId: '', artwork: '',
        playlistId: album ? (playlist ? playlist[1] : '') : id.replace(/^VL/, ''), tracks: [],
      };
      cut(text, COLLECTION_HEADERS.concat([SEARCH_ITEM]), function (key, node) {
        if (key === SEARCH_ITEM) {
          const item = listItem(node);
          if (item && item.videoId) page.tracks.push(item);
          return;
        }
        page.title = joined(node.title);
        page.subtitle = joined(node.subtitle);
        page.artist = joined(node.straplineTextOne);
        page.artistId = linked(node.straplineTextOne, ARTIST_PREFIX) || linked(node.subtitle, ARTIST_PREFIX);
        page.artwork = thumbnail(node.thumbnail, ARTIST_PHOTO_MIN_WIDTH);
      });
      post(page);
      event('collection', (album ? 'album, ' : 'playlist, ') + page.tracks.length + ' tracks ('
        + Math.round(text.length / 1024) + ' KB)');
    } catch (e) {
      post({ type: 'collection', id: id, failed: true });
      event('error', 'collection: ' + e);
    }
  }

  // The signed-in user's playlists, for the picker in the app window.
  async function playlists() {
    const text = await api(BROWSE_ENDPOINT, { browseId: LIBRARY_PLAYLISTS });
    const items = [];
    const shapes = []; // per tile: subtitle parts, d = can delete, e = can edit
    cut(text, [LIBRARY_ITEM], function (key, node) {
      const browseId = find(node.navigationEndpoint, 'browseId') || '';
      const title = find(node.title, 'text') || '';
      if (browseId.indexOf(PLAYLIST_BROWSE_PREFIX) !== 0 || !title) return; // e.g. the "New playlist" tile
      const subtitle = ((node.subtitle && node.subtitle.runs) || []).map(function (run) { return run.text; }).join('');
      const raw = JSON.stringify(node);
      shapes.push(((node.subtitle && node.subtitle.runs) || []).filter(function (run) { return run.text !== ' • '; }).length
        + (raw.indexOf('deletePlaylistEndpoint') !== -1 ? 'd' : '') + (raw.indexOf('playlistEditEndpoint') !== -1 ? 'e' : ''));
      items.push({
        id: browseId.slice(PLAYLIST_BROWSE_PREFIX.length),
        title: title,
        subtitle: subtitle,
        artwork: thumbnail(node.thumbnailRenderer),
        // Only the owner's tiles offer "Delete playlist".
        own: raw.indexOf('deletePlaylistEndpoint') !== -1,
      });
    });
    post({ type: 'playlists', items: items });
    event('library', items.length + ' playlists (response ' + Math.round(text.length / 1024) + ' KB), shapes ' + shapes.join(' '));
  }

  // A new private playlist, with the track in it when one is given. The
  // library is asked again so the list shows it.
  async function createPlaylist(title, videoId) {
    const text = await api(CREATE_PLAYLIST_ENDPOINT,
      { title: title, privacyStatus: 'PRIVATE', videoIds: videoId ? [videoId] : [] });
    const id = JSON.parse(text).playlistId || '';
    if (!id) throw new Error('no playlist id in the reply');
    post({ type: 'playlistEdit', action: 'created', playlistId: id, title: title, videoId: videoId || '' });
    event('playlist', 'created' + (videoId ? ' with ' + videoId : ' empty'));
    await playlists();
  }

  // The user's playlists that already hold a track, from YouTube's Save
  // dialog. It lists Watch Later and video playlists too; the app shows only
  // its own. Returned to the caller.
  async function playlistsWith(videoId) {
    const context = Object.assign({}, ytcfg.get('INNERTUBE_CONTEXT'));
    context.client = Object.assign({}, context.client, WEB_CLIENT);
    const text = await api(ADD_TO_PLAYLIST_ENDPOINT, { context: context, videoIds: [videoId] });
    const ids = [];
    let seen = 0;
    cut(text, ['playlistAddToOptionRenderer'], function (key, node) {
      seen++;
      if (node.containsSelectedVideos === 'ALL' && node.playlistId) ids.push(node.playlistId);
    });
    event('playlist', videoId + ' is in ' + ids.length + ' of ' + seen + ' playlists' + (ids.length ? ': ' + ids.join(' ') : ''));
    return ids;
  }

  // Adds a track at the end, as YouTube Music does, and skips it when it is
  // there already: an empty list of results then says so.
  async function addToPlaylist(playlistId, videoId) {
    const text = await api(EDIT_PLAYLIST_ENDPOINT, { playlistId: playlistId, actions: [
      { action: 'ACTION_ADD_VIDEO', addedVideoId: videoId, dedupeOption: 'DEDUPE_OPTION_SKIP' }] });
    const reply = JSON.parse(text);
    if (reply.status !== 'STATUS_SUCCEEDED') throw new Error('status ' + reply.status);
    const added = (reply.playlistEditResults || []).length > 0;
    post({ type: 'playlistEdit', action: added ? 'added' : 'already', playlistId: playlistId, title: '', videoId: videoId });
    event('playlist', (added ? 'added ' : 'already had ') + videoId);
    await playlists();
  }

  async function renamePlaylist(playlistId, title) {
    const text = await api(EDIT_PLAYLIST_ENDPOINT, { playlistId: playlistId, actions: [
      { action: 'ACTION_SET_PLAYLIST_NAME', playlistName: title }] });
    const reply = JSON.parse(text);
    if (reply.status !== 'STATUS_SUCCEEDED') throw new Error('status ' + reply.status);
    post({ type: 'playlistEdit', action: 'renamed', playlistId: playlistId, title: title, videoId: '' });
    event('playlist', 'renamed ' + playlistId);
    await playlists();
  }

  async function deletePlaylist(playlistId) {
    await api(DELETE_PLAYLIST_ENDPOINT, { playlistId: playlistId });
    post({ type: 'playlistEdit', action: 'deleted', playlistId: playlistId, title: '', videoId: '' });
    event('playlist', 'deleted ' + playlistId);
    await playlists();
  }

  // Out of a playlist by video ID alone, as the Save dialog unchecks it.
  async function removeVideo(playlistId, videoId) {
    try {
      const text = await api(EDIT_PLAYLIST_ENDPOINT, { playlistId: playlistId, actions: [
        { action: 'ACTION_REMOVE_VIDEO_BY_VIDEO_ID', removedVideoId: videoId }] });
      const reply = JSON.parse(text);
      if (reply.status !== 'STATUS_SUCCEEDED') throw new Error('status ' + reply.status);
      post({ type: 'playlistEdit', action: 'removed', playlistId: playlistId, title: '', videoId: videoId });
      event('playlist', 'removed ' + videoId + ' by video ID');
      if (listing && listing.id === playlistId) await tracks(playlistId);
      await playlists();
    } catch (e) {
      event('error', 'removeVideo: ' + e);
    }
  }

  // Takes one entry out of a playlist by its place there; the open list
  // drops it too, so playing from a track still finds the right one.
  async function removeFromPlaylist(playlistId, videoId, setVideoId) {
    const text = await api(EDIT_PLAYLIST_ENDPOINT, { playlistId: playlistId, actions: [
      { action: 'ACTION_REMOVE_VIDEO', removedVideoId: videoId, setVideoId: setVideoId }] });
    const reply = JSON.parse(text);
    if (reply.status !== 'STATUS_SUCCEEDED') throw new Error('status ' + reply.status);
    if (listing && listing.id === playlistId) {
      listing.tracks = listing.tracks.filter(function (entry) { return entry.setId !== setVideoId; });
      postTracks(listing.tracks, false);
    }
    post({ type: 'playlistEdit', action: 'removed', playlistId: playlistId, title: '', videoId: videoId });
    event('playlist', 'removed ' + videoId);
    await playlists();
  }

  // WebKit's own list of AirPlay speakers, for the element that plays. It
  // opens where the pointer last was in the page (PlayerController puts it
  // there). The player keeps one element from track to track, and the
  // speaker with it.
  // WebKit shows nothing for an element without media, as after a launch
  // before the first Play; the app starts the track, and this waits for it.
  let airPlayWait = null;
  function showAirPlay() {
    clearInterval(airPlayWait);
    const started = Date.now();
    const attempt = function () {
      const video = player && player.querySelector('video');
      if (video && video.webkitShowPlaybackTargetPicker && video.readyState >= 1) {
        clearInterval(airPlayWait);
        event('airplay', 'list asked for, source ' + (video.currentSrc || 'none').split(':')[0]
          + ', after ' + (Date.now() - started) + ' ms');
        video.webkitShowPlaybackTargetPicker();
        return true;
      }
      if (Date.now() - started > AIRPLAY_WAIT_MS) {
        clearInterval(airPlayWait);
        event('airplay', 'no media to send after ' + AIRPLAY_WAIT_MS + ' ms');
        post({ type: 'airplay', failed: true });
      }
      return false;
    };
    if (!attempt()) airPlayWait = setInterval(attempt, 200);
  }

  // Whether the sound really goes to a speaker, from the element itself.
  // Asked with every report too: when the player changes its source for
  // the speaker (a stream AirPlay takes, in place of the usual one), the
  // event does not always come.
  let onAirPlay = false;
  function checkAirPlay() {
    const video = player && player.querySelector('video');
    const on = !!(video && video.webkitCurrentPlaybackTargetIsWireless);
    if (on === onAirPlay) return;
    onAirPlay = on;
    event('airplay', (on ? 'on' : 'off') + ', source ' + ((video && video.currentSrc) || 'none').split(':')[0]);
    post({ type: 'airplay', on: on });
  }
  document.addEventListener('webkitcurrentplaybacktargetiswirelesschanged', checkAirPlay, true);

  window.__bside = {
    findSongs(query) { return findSongs(query); },
    playlistsWith(videoId) { return playlistsWith(videoId); },
    removeVideo(playlistId, videoId) { removeVideo(playlistId, videoId); },
    renamePlaylist(playlistId, title) {
      renamePlaylist(playlistId, title).catch(function (e) { event('error', 'playlist edit: ' + e); });
    },
    deletePlaylist(playlistId) {
      deletePlaylist(playlistId).catch(function (e) { event('error', 'playlist edit: ' + e); });
    },
    playQueued(index, videoId) { playQueued(index, videoId); },
    removeQueued(index, videoId) { removeQueued(index, videoId); },
    moveQueued(index, videoId, to) { moveQueued(index, videoId, to); },
    playNext(videoId, title, artist) { playNext(videoId, title, artist); },
    load(kind, id, startSeconds, options) {
      load(kind, id, startSeconds, options).catch(function (e) { event('error', 'load: ' + e); });
    },
    play() { if (player) { endCue(); player.playVideo(); } },
    pause() { if (player) { starting = false; player.pauseVideo(); } },
    toggle() {
      if (!player) return;
      if (cue) { endCue(); return player.playVideo(); }
      if (starting) { starting = false; return player.pauseVideo(); }
      player.getPlayerState() === PLAYING ? player.pauseVideo() : player.playVideo();
    },
    next() {
      if (playAt(queueIndex + 1)) return;
      if (repeat === 'all' && playAt(0, 0)) return;
      event('error', 'next: end of queue');
    },
    previous() {
      if (!player) return;
      if (player.getCurrentTime() > RESTART_THRESHOLD_S || !playAt(queueIndex - 1)) player.seekTo(0, true);
    },
    seek(seconds) { if (player) player.seekTo(seconds, true); },
    volume(level) {
      volume = Math.max(0, Math.min(100, Number(level) || 0));
      if (player) player.setVolume(volume);
    },
    airPlay() { showAirPlay(); },
    // Debug: what a browse page holds, as counts and shelf titles.
    async probe(id) {
      const text = await api(BROWSE_ENDPOINT, { browseId: id });
      const count = function (key) { return text.split('"' + key + '"').length - 1; };
      const titles = [];
      const pattern = /"(?:musicShelfRenderer|musicCarouselShelfBasicHeaderRenderer)":\{"title":\{"runs":\[\{"text":"([^"]+)"/g;
      for (let found; (found = pattern.exec(text)) && titles.length < 30;) titles.push(found[1]);
      return id + ': ' + Math.round(text.length / 1024) + ' KB, ' + count('musicResponsiveListItemRenderer') + ' rows, '
        + count('musicTwoRowItemRenderer') + ' tiles, ' + count('videoId') + ' video IDs, continuation '
        + (text.indexOf('ontinuationData') !== -1) + ', shelves: ' + titles.join(' | ');
    },
    repeat(mode) {
      repeat = ['off', 'all', 'one'].indexOf(mode) !== -1 ? mode : 'off';
      report();
    },
    playlists() {
      playlists().catch(function (e) { event('error', 'playlists: ' + e); });
    },
    tracks(id) {
      tracks(id).catch(function (e) { event('error', 'tracks: ' + e); });
    },
    moreTracks() {
      moreTracks().catch(function (e) { event('error', 'tracks: ' + e); });
    },
    playListing: playListing,
    search(query, kind) {
      search(query, kind).catch(function (e) { event('error', 'search: ' + e); });
    },
    artist: artist,
    collection: collection,
    lyrics(videoId) {
      lyrics(videoId).catch(function (e) { event('error', 'lyrics: ' + e); });
    },
    createPlaylist(title, videoId) {
      createPlaylist(title, videoId).catch(function (e) { event('error', 'playlist edit: ' + e); });
    },
    removeFromPlaylist(playlistId, videoId, setVideoId) {
      removeFromPlaylist(playlistId, videoId, setVideoId).catch(function (e) { event('error', 'playlist edit: ' + e); });
    },
    addToPlaylist(playlistId, videoId) {
      addToPlaylist(playlistId, videoId).catch(function (e) { event('error', 'playlist edit: ' + e); });
    },
    like(videoId, on) {
      api(on ? LIKE_ENDPOINT : UNLIKE_ENDPOINT, { target: { videoId: videoId } }).then(function () {
        queue.forEach(function (entry) { if (entry.id === videoId) entry.like = on ? LIKED : 'INDIFFERENT'; });
        event('like', videoId + (on ? ' liked' : ' unliked'));
        report();
      }).catch(function (e) { event('error', 'like: ' + e); });
    },
    report: report,
  };

  MEDIA_EVENTS.forEach(function (name) {
    document.addEventListener(name, report, true);
  });

  // The music stopping by itself for want of data: written to the log with
  // how long it lasted, so a report of "it cut out" can be looked up.
  let waitingSince = 0;
  document.addEventListener('waiting', function () {
    if (!waitingSince) waitingSince = Date.now();
  }, true);
  document.addEventListener('playing', holdCue, true);
  document.addEventListener('timeupdate', holdCue, true);
  document.addEventListener('playing', function (e) {
    const waited = waitingSince ? Date.now() - waitingSince : 0;
    waitingSince = 0;
    if (waited < STALL_LOG_MS) return;
    const track = queue[queueIndex];
    event('stall', (track ? track.id : '?') + ' waited ' + (waited / 1000).toFixed(1) + ' s at '
      + Math.round(e.target.currentTime || 0) + ' s');
  }, true);
  setInterval(report, REPORT_INTERVAL_MS);

  boot().catch(function (e) { event('error', 'boot: ' + e); });
})();
