export interface Env {
  MEDIA_BUCKET: R2Bucket;
  FIREBASE_WEB_KEY: string;
  MEDIA_PUBLIC_BASE_URL: string;
  ALLOWED_ORIGIN?: string;
  METERED_APP_NAME?: string;
  METERED_TURN_API_KEY?: string;
}
const cors = (env: Env) => ({
  'Access-Control-Allow-Origin': env.ALLOWED_ORIGIN || '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type, X-Content-Type, X-Media-Scope, X-Conversation-Id',
  'Access-Control-Max-Age': '86400',
});
function bearerToken(request: Request): string | null {
  const value = request.headers.get('Authorization') || '';
  const match = value.match(/^Bearer\s+(.+)$/i);
  return match?.[1] || null;
}
async function authenticatedUid(request: Request, env: Env): Promise<string | null> {
  const token = bearerToken(request);
  if (!token || !env.FIREBASE_WEB_KEY) return null;
  const response = await fetch('https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=' + env.FIREBASE_WEB_KEY, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ idToken: token }),
  });
  if (!response.ok) return null;
  const body = await response.json() as { users?: Array<{ localId?: string }> };
  return body.users?.[0]?.localId || null;
}

async function isConversationMember(request: Request, conversationId: string, uid: string): Promise<boolean> {
  // Use the caller's Firebase ID token so Firestore Security Rules enforce membership.
  // No Admin SDK key or privileged credential is exposed to this Worker.
  const token = bearerToken(request);
  if (!token || !/^[A-Za-z0-9_-]{1,128}$/.test(conversationId)) return false;
  const url = 'https://firestore.googleapis.com/v1/projects/dejavu-94bc5/databases/(default)/documents/conversations/' + encodeURIComponent(conversationId);
  const response = await fetch(url, { headers: { Authorization: 'Bearer ' + token } });
  if (!response.ok) return false;
  const document = await response.json() as {
    fields?: { members?: { arrayValue?: { values?: Array<{ stringValue?: string }> } } }
  };
  const members = document.fields?.members?.arrayValue?.values ?? [];
  return members.some((member) => member.stringValue === uid);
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
      if (!env.METERED_APP_NAME || !env.METERED_TURN_API_KEY) {
        return json({ error: 'Free Metered Open Relay credentials are not configured on this Worker' }, 503, env);
      }
      const endpoint = 'https://' + encodeURIComponent(env.METERED_APP_NAME) +
        '.metered.live/api/v1/turn/credentials?apiKey=' +
        encodeURIComponent(env.METERED_TURN_API_KEY);
      const relay = await fetch(endpoint, { method: 'GET' });
      if (!relay.ok) return json({ error: 'Metered Open Relay credential service rejected the request' }, 502, env);
      const ice = await relay.json() as unknown;
      if (Array.isArray(ice) && ice.length > 0 &&
          ice.every((entry) => entry && typeof entry === 'object' && 'urls' in entry)) {
        return json({ iceServers: ice }, 200, env);
      }
      return json({ error: 'Metered Open Relay returned an invalid ICE server list' }, 502, env);
    }
    if (request.method !== 'POST' || path !== '/upload') return json({ error: 'Not found' }, 404, env);
    const uid = await authenticatedUid(request, env);
    if (!uid) return json({ error: 'Authentication required' }, 401, env);
    const scope = request.headers.get('X-Media-Scope') || '';
    const contentType = request.headers.get('X-Content-Type') || '';
    const declaredHeader = request.headers.get('Content-Length');
    const declaredSize = declaredHeader ? Number(declaredHeader) : 0;
    const allowed = new Set(['image/jpeg', 'image/png', 'image/webp', 'video/mp4', 'video/webm', 'audio/mpeg', 'audio/mp4', 'audio/aac', 'audio/ogg', 'audio/wav', 'audio/webm', 'application/pdf', 'text/plain', 'application/zip', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']);
    if (!['profiles', 'moments', 'conversations'].includes(scope)) return json({ error: 'Unsupported media scope' }, 400, env);
    if (!allowed.has(contentType)) return json({ error: 'Unsupported media type' }, 415, env);
    const maxBytes = scope === 'profiles' ? 5 * 1024 * 1024 : scope === 'moments' ? 30 * 1024 * 1024 : 40 * 1024 * 1024;
    if (declaredHeader && (!Number.isFinite(declaredSize) || declaredSize < 1 || declaredSize > maxBytes)) return json({ error: 'Media size limit exceeded' }, 413, env);
    const conversationId = request.headers.get('X-Conversation-Id') || '';
    if (scope === 'conversations') {
      if (!/^[A-Za-z0-9_-]{1,128}$/.test(conversationId)) return json({ error: 'Invalid conversation ID' }, 400, env);
      if (!await isConversationMember(request, conversationId, uid)) return json({ error: 'You are not a member of this conversation' }, 403, env);
    }
    if (!request.body) return json({ error: 'Empty upload' }, 400, env);
    const bytes = await request.arrayBuffer();
    if (bytes.byteLength < 1 || bytes.byteLength > maxBytes || (declaredHeader && bytes.byteLength !== declaredSize)) return json({ error: 'Upload size does not match declared size or exceeds limit' }, 413, env);
    if (!env.MEDIA_PUBLIC_BASE_URL) return json({ error: 'R2 public media domain is not configured' }, 503, env);
    const ext = contentType === 'image/jpeg' ? 'jpg' : contentType.split('/')[1].replace('vnd.openxmlformats-officedocument.', '');
    const key = scope === 'conversations' ? 'conversations/' + conversationId + '/' + uid + '/' + crypto.randomUUID() + '.' + ext : scope + '/' + uid + '/' + crypto.randomUUID() + '.' + ext;
    await env.MEDIA_BUCKET.put(key, bytes, { httpMetadata: { contentType }, customMetadata: { ownerUid: uid, scope, ...(scope === 'conversations' ? { conversationId } : {}) } });
    const base = env.MEDIA_PUBLIC_BASE_URL.replace(/\/$/, '');
    return json({ key, url: base + '/' + key, bytes: bytes.byteLength }, 201, env);
  },
};