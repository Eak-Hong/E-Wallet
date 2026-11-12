'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"assets/AssetManifest.bin": "438dfbc897b31fe805db354bb4a787fe",
"assets/AssetManifest.bin.json": "45c100eefb7c614efc2ad93906473e12",
"assets/AssetManifest.json": "68ca4785d6a23dd06cb2e20e0848dcd2",
"assets/assets/animations/pending.json": "95cde0a1426749f4ad80003b07f208fa",
"assets/assets/animations/pending_backup.json": "1da5de467b34e5deeacb5e8f829caceb",
"assets/assets/animations/pending_before_color_fix.json": "95cde0a1426749f4ad80003b07f208fa",
"assets/assets/animations/transfer_success.json": "05bda9abb52bc2bdbe5f8af9914a2d9c",
"assets/assets/images/app_logo.png": "b599fc2e2bc5a9bb9b3ac1af27063cd2",
"assets/assets/images/app_logo_splash.png": "6fc1438982be3bdfefda84475cdb02d3",
"assets/assets/images/E-Wallet-logo.jpg": "92155fd8e57d74cc2cd77f2de5ea7198",
"assets/assets/images/ewallet_logo.png": "5a72da4a71a444ceebe14d67789a7bb8",
"assets/assets/images/qr_code.jpg": "665fa6d279a7f5062600112a6d986947",
"assets/FontManifest.json": "dc3d03800ccca4601324923c0b1d6d57",
"assets/fonts/MaterialIcons-Regular.otf": "e892283557d52cfac94beb50517aa1d6",
"assets/NOTICES": "0364fb70c7466f8cbbb8df3d929552b9",
"assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "33b7d9392238c04c131b6ce224e13711",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"canvaskit/canvaskit.js": "140ccb7d34d0a55065fbd422b843add6",
"canvaskit/canvaskit.js.symbols": "58832fbed59e00d2190aa295c4d70360",
"canvaskit/canvaskit.wasm": "07b9f5853202304d3b0749d9306573cc",
"canvaskit/chromium/canvaskit.js": "5e27aae346eee469027c80af0751d53d",
"canvaskit/chromium/canvaskit.js.symbols": "193deaca1a1424049326d4a91ad1d88d",
"canvaskit/chromium/canvaskit.wasm": "24c77e750a7fa6d474198905249ff506",
"canvaskit/skwasm.js": "1ef3ea3a0fec4569e5d531da25f34095",
"canvaskit/skwasm.js.symbols": "0088242d10d7e7d6d2649d1fe1bda7c1",
"canvaskit/skwasm.wasm": "264db41426307cfc7fa44b95a7772109",
"canvaskit/skwasm_heavy.js": "413f5b2b2d9345f37de148e2544f584f",
"canvaskit/skwasm_heavy.js.symbols": "3c01ec03b5de6d62c34e17014d1decd3",
"canvaskit/skwasm_heavy.wasm": "8034ad26ba2485dab2fd49bdd786837b",
"favicon.png": "1b8f679ef011f8c594a9d423db4b064e",
"firebase-messaging-sw.js": "d940c00a778125cd14d019147c335c40",
"flutter.js": "888483df48293866f9f41d3d9274a779",
"flutter_bootstrap.js": "ca2e9858ba03363a04244b1793ce8dc2",
"icons/Icon-192.png": "d4101cf98457570943d4061ce9a4f58a",
"icons/Icon-512.png": "172b6b8ea40a34646a74a7af0a85f758",
"icons/Icon-maskable-192.png": "d4101cf98457570943d4061ce9a4f58a",
"icons/Icon-maskable-512.png": "172b6b8ea40a34646a74a7af0a85f758",
"index.html": "00eea59508cd0e97e550e63681a8f222",
"/": "00eea59508cd0e97e550e63681a8f222",
"main.dart.js": "25d193fb721b9421813d310293bc2825",
"manifest.json": "947049bc66ea4309a0f28d057ec709d7",
"OneSignalSDKWorker.js": "bb342b01d13bebb317c67b881692efd3",
"splash/img/dark-1x.png": "1a8227a7bc8344ef2a94fab36a18131a",
"splash/img/dark-2x.png": "162973d261fdad3ec381aa73db7211ab",
"splash/img/dark-3x.png": "4ea1168544d66915b3fe09b70b81f6c0",
"splash/img/dark-4x.png": "51f2efe5bb3e05a828619018ec0d6f0f",
"splash/img/light-1x.png": "1a8227a7bc8344ef2a94fab36a18131a",
"splash/img/light-2x.png": "162973d261fdad3ec381aa73db7211ab",
"splash/img/light-3x.png": "4ea1168544d66915b3fe09b70b81f6c0",
"splash/img/light-4x.png": "51f2efe5bb3e05a828619018ec0d6f0f",
"version.json": "7bd5be3749b67011f5b3cdf9db613454"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
