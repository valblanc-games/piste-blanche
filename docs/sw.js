/* Piste blanche hors ligne : la dernière version si internet répond vite, sinon celle gardée sur le téléphone */
const C='piste-blanche-b6ddfd3ee8',F=['./','icone-180.png','icone-192.png','manifest.webmanifest','confidentialite.html'];
self.addEventListener('install',e=>e.waitUntil(caches.open(C).then(c=>c.addAll(F)).then(()=>self.skipWaiting())));
self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(L=>Promise.all(L.filter(k=>k.startsWith('piste-blanche-')&&k!=C).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',e=>{const r=e.request,u=new URL(r.url);if(r.method!='GET'||u.origin!=location.origin)return;const page=r.mode=='navigate'&&!/confidentialite/.test(u.pathname),key=page?'./':r;
 e.respondWith((async()=>{const c=await caches.open(C),old=await c.match(key),net=fetch(r,{cache:'no-cache'}).then(a=>{if(a.ok)c.put(key,a.clone());return a});if(!old)return net;if(!page)return old;
  return Promise.race([net.catch(()=>old),new Promise(f=>setTimeout(()=>f(old),2500))])})())});
