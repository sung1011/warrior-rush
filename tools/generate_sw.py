#!/usr/bin/env python3
"""Generate a two-tier Service Worker for Warrior Rush Web builds.

- ENGINE_CACHE (keyed by index.wasm SHA-256): Cache-First for index.wasm & audio worklets,
  so repeat visits and game-only updates NEVER re-download the engine WASM.
- APP_CACHE (keyed by index.pck + index.js SHA-256): Cache-First for game PCK/JS/icons,
  automatically refreshed when game code or assets change.
- HTML navigation: Network-First with fast cache fallback so new releases activate cleanly.
"""

import hashlib
from pathlib import Path


def file_sha(path: Path) -> str:
    h = hashlib.sha256()
    if path.exists():
        h.update(path.read_bytes())
    return h.hexdigest()[:12]


def main() -> None:
    web_dir = Path("build/web")
    wasm_hash = file_sha(web_dir / "index.wasm")
    app_hasher = hashlib.sha256()
    for name in ("index.pck", "index.js", "index.icon.png", "index.180x180.png"):
        p = web_dir / name
        if p.exists():
            app_hasher.update(p.read_bytes())
    app_hash = app_hasher.hexdigest()[:12]

    sw_code = f"""const ENGINE_CACHE = 'wr-engine-{wasm_hash}';
const APP_CACHE = 'wr-app-v2-{app_hash}';
const KEEP_CACHES = [ENGINE_CACHE, APP_CACHE];

self.addEventListener('install', () => {{
  self.skipWaiting();
}});

self.addEventListener('message', (event) => {{
  if (event.data && event.data.type === 'SKIP_WAITING') {{
    self.skipWaiting();
  }}
}});

self.addEventListener('activate', (event) => {{
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(keys.filter((k) => !KEEP_CACHES.includes(k)).map((k) => caches.delete(k))))
      .then(() => self.clients.claim())
      .then(() => self.clients.matchAll({{ type: 'window', includeUncontrolled: true }}))
      .then((clients) => {{
        for (const client of clients) {{
          client.postMessage({{ type: 'WR_SW_UPDATED', appCache: APP_CACHE }});
        }}
      }})
  );
}});

async function cacheFirst(request, cacheName) {{
  const cache = await caches.open(cacheName);
  const cached = await cache.match(request, {{ ignoreSearch: true }});
  if (cached) return cached;
  const resp = await fetch(request, {{ cache: 'no-cache' }});
  if (resp && resp.ok) {{
    cache.put(request, resp.clone());
  }}
  return resp;
}}

async function networkFirst(request, cacheName) {{
  const cache = await caches.open(cacheName);
  try {{
    const resp = await fetch(request, {{ cache: 'no-cache' }});
    if (resp && resp.ok) {{
      cache.put(request, resp.clone());
    }}
    return resp;
  }} catch (_err) {{
    const cached = await cache.match(request, {{ ignoreSearch: true }});
    if (cached) return cached;
    throw _err;
  }}
}}

self.addEventListener('fetch', (event) => {{
  if (event.request.method !== 'GET') return;
  const url = new URL(event.request.url);
  if (url.origin !== self.location.origin) return;
  const p = url.pathname;

  if (p.endsWith('.wasm') || p.endsWith('.worklet.js')) {{
    event.respondWith(cacheFirst(event.request, ENGINE_CACHE));
    return;
  }}

  if (p.endsWith('.pck') || p.endsWith('.js') || p.endsWith('.png') || p.endsWith('.json')) {{
    if (p.endsWith('service.worker.js')) return;
    event.respondWith(cacheFirst(event.request, APP_CACHE));
    return;
  }}

  event.respondWith(networkFirst(event.request, APP_CACHE));
}});
"""
    (web_dir / "index.service.worker.js").write_text(sw_code, encoding="utf-8")
    print(f"[sw] Generated two-tier SW: ENGINE_CACHE=wr-engine-{wasm_hash}, APP_CACHE=wr-app-v2-{app_hash}")


if __name__ == "__main__":
    main()
