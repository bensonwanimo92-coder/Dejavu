export interface Env {
  MEDIA_BUCKET: R2Bucket;
  FIREBASE_WEB_API_KEY: string;
  MEDIA_PUBLIC_BASE_URL: string;
  ALLOWED_ORIGIN?: string;
  CLOUDFLARE_TURN_KEY_ID?: string;
  CLOUDFLARE_TURN_API_TOKEN?: string;
}
const cors = (env: Env) => ({
  'Access-Control-Allow-Origin': env.ALLOWED_ORIGIN || '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type, X-Content-Type, X-Media-Scope',
  'Access-Control-Max-Age': '86400',
});
async function authenticatedUid(request: Request, env: Env): Promise<string | null> {
  const token = request.headers.get('Authorization')?.replace(/^Bearer\s+/i, '');
  if (!token || !env.FIREBASE_WEB_API_KEY) return null;
  const response = await fetch('https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=' + env.FIREBASE_WEB_API_KEY, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ idToken: token }),
  });
  if (!response.ok) return null;
  const body = await response.json() as { users?: Array<{ localId?: string }> };
  return body.users?.[0]?.localId || null;
}
function json(data: unknown, status: number, env: Env): Response {
  return new Response(JSON.stringify(data), { status, headers: { ...cors(env), 'Content-Type': 'application/json' } });
}
export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method === 'OPTIONS') return new Response(null, { headers: cors(env) });
    const path = new URL(request.url).pathname;
    if (request.method === 'POST' && path === '/turn-credentials') {
      const uid = await authenticatedUid(request, env);
      if (!uid) return json({ error: 'Authentication required' }, 401, env);
      if (!env.CLOUDFLARE_TURN_KEY_ID || !env.CLOUDFLARE_TURN_API_TOKEN) {
        return json({ error: 'TURN relay is not configured on this Worker' }, 503, env);
      }
      const relay = await fetch('https://rtc.live.cloudflare.com/v1/turn/keys/' + env.CLOUDFLARE_TURN_KEY_ID + '/credentials/generate-ice-servers', {
        method: 'POST',
        headers: { 'Authorization': 'Bearer ' + env.CLOUDFLARE_TURN_API_TOKEN, 'Content-Type': 'application/json' },
        body: JSON.stringify({ ttl: 3600 }),
      });
      const relayBody = await relay.json() as { iceServers?: unknown };
      if (!relay.ok) return json({ error: 'TURN credential service rejected the request' }, 502, env);
      const ice = relayBody.iceServers;
      if (Array.isArray(ice)) return json({ iceServers: ice }, 200, env);
      if (ice && typeof ice === 'object' && 'urls' in ice) return json({ iceServers: [ice] }, 200, env);
      return json({ error: 'TURN provider returned an invalid ICE server list' }, 502, env);
    }
    if (request.method !== 'POST' || path !== '/upload') return json({ error: 'Not found' }, 404, env);
    const uid = await authenticatedUid(request, env);
    if (!uid) return json({ error: 'Authentication required' }, 401, env);
    const scope = request.headers.get('X-Media-Scope') || '';
    const contentType = request.headers.get('X-Content-Type') || '';
    const declaredHeader = request.headers.get('Content-Length');
    const declaredSize = declaredHeader ? Number(declaredHeader) : 0;
    const allowed = new Set(['image/jpeg', 'image/png', 'image/webp', 'video/mp4']);
    if (!['profiles', 'moments'].includes(scope)) return json({ error: 'Unsupported media scope' }, 400, env);
    if (!allowed.has(contentType)) return json({ error: 'Unsupported media type' }, 415, env);
    const maxBytes = scope === 'profiles' ? 5 * 1024 * 1024 : 30 * 1024 * 1024;
    if (declaredHeader && (!Number.isFinite(declaredSize) || declaredSize < 1 || declaredSize > maxBytes)) return json({ error: 'Media size limit exceeded' }, 413, env);
    if (!request.body) return json({ error: 'Empty upload' }, 400, env);
    const bytes = await request.arrayBuffer();
    if (bytes.byteLength < 1 || bytes.byteLength > maxBytes || (declaredHeader && bytes.byteLength !== declaredSize)) return json({ error: 'Upload size does not match declared size or exceeds limit' }, 413, env);
    if (!env.MEDIA_PUBLIC_BASE_URL) return json({ error: 'R2 public media domain is not configured' }, 503, env);
    const ext = contentType === 'image/jpeg' ? 'jpg' : contentType.split('/')[1];
    const key = scope + '/' + uid + '/' + crypto.randomUUID() + '.' + ext;
    await env.MEDIA_BUCKET.put(key, bytes, { httpMetadata: { contentType }, customMetadata: { ownerUid: uid, scope } });
    const base = env.MEDIA_PUBLIC_BASE_URL.replace(/\/$/, '');
    return json({ key, url: base + '/' + key, bytes: bytes.byteLength }, 201, env);
  },
};