import { initializeApp } from 'firebase-admin/app';
import { getFirestore, FieldValue } from 'firebase-admin/firestore';
import { onCall, HttpsError } from 'firebase-functions/v2/https';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';

initializeApp();
const db = getFirestore();

/** Reserve a normalized username transactionally. App Check enforcement should be enabled
 * after App Check setup; authentication and server validation are mandatory here. */
export const reserveUsername = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const raw = typeof request.data?.username === 'string' ? request.data.username : '';
  const username = raw.trim().toLowerCase();
  if (!/^[a-z0-9_]{3,24}$/.test(username)) throw new HttpsError('invalid-argument', 'Username must be 3–24 characters: letters, numbers or underscores.');
  if (/^(admin|support|system|dejavu|de_javu)$/.test(username)) throw new HttpsError('invalid-argument', 'This username is reserved.');
  const nameRef = db.collection('usernames').doc(username);
  const userRef = db.collection('users').doc(uid);
  await db.runTransaction(async (tx) => {
    const [nameSnap, userSnap] = await Promise.all([tx.get(nameRef), tx.get(userRef)]);
    if (nameSnap.exists && nameSnap.data()?.uid !== uid) throw new HttpsError('already-exists', 'Username is already taken.');
    const old = userSnap.data()?.username;
    if (old && old !== username) throw new HttpsError('failed-precondition', 'Username changes are not yet supported.');
    tx.set(nameRef, { uid, username, createdAt: nameSnap.exists ? nameSnap.data()?.createdAt : FieldValue.serverTimestamp() });
    tx.set(userRef, { username, usernameUpdatedAt: FieldValue.serverTimestamp() }, { merge: true });
  });
  return { username };
});

/** Lookup returns only the UID and normalized username, never a profile document. */
export const lookupUsername = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const username = typeof request.data?.username === 'string' ? request.data.username.trim().toLowerCase() : '';
  if (!/^[a-z0-9_]{3,24}$/.test(username)) throw new HttpsError('invalid-argument', 'Invalid username.');
  const snap = await db.collection('usernames').doc(username).get();
  if (!snap.exists) return { found: false };
  return { found: true, uid: snap.data()?.uid, username };
});

/** Server-authoritative group creation; clients cannot forge owner or membership. */
export const createGroup = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const title = typeof request.data?.title === 'string' ? request.data.title.trim() : '';
  const description = typeof request.data?.description === 'string' ? request.data.description.trim() : '';
  const rawMembers = request.data?.members;
  if (!title || title.length > 80) throw new HttpsError('invalid-argument', 'Group title must be 1–80 characters.');
  if (description.length > 500) throw new HttpsError('invalid-argument', 'Description is too long.');
  if (!Array.isArray(rawMembers) || rawMembers.some((x: unknown) => typeof x !== 'string'))
    throw new HttpsError('invalid-argument', 'Members must be a list of user IDs.');
  const members = [...new Set<string>(rawMembers)];
  if (!members.includes(uid)) members.push(uid);
  if (members.length < 3 || members.length > 100)
    throw new HttpsError('invalid-argument', 'Groups require 3–100 people including you.');
  const conversationRef = db.collection('conversations').doc();
  const groupRef = db.collection('groups').doc(conversationRef.id);
  await db.runTransaction(async (tx) => {
    const blockRefs = members.filter((m) => m !== uid).map((m) => db.collection('users').doc(uid).collection('blocks').doc(m));
    const blockSnaps = await Promise.all(blockRefs.map((r) => tx.get(r)));
    if (blockSnaps.some((s) => s.exists)) throw new HttpsError('failed-precondition', 'Remove blocked users before creating this group.');
    tx.create(conversationRef, { members, type: 'group', ownerId: uid, title, createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp() });
    tx.create(groupRef, { members, ownerId: uid, title, description, createdAt: FieldValue.serverTimestamp() });
    for (const member of members) {
      tx.set(db.collection('users').doc(member).collection('chats').doc(conversationRef.id), {
        conversationId: conversationRef.id, type: 'group', title, updatedAt: FieldValue.serverTimestamp(),
      });
    }
  });
  return { conversationId: conversationRef.id };
});

/** Owner-only group member addition; membership and chat indexes change atomically. */
export const addGroupMember = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId : '';
  const targetUid = typeof request.data?.targetUid === 'string' ? request.data.targetUid : '';
  if (!chatId || !targetUid || targetUid === uid) throw new HttpsError('invalid-argument', 'Invalid group or member.');
  const conversationRef = db.collection('conversations').doc(chatId);
  const groupRef = db.collection('groups').doc(chatId);
  await db.runTransaction(async (tx) => {
    const [conversationSnap, groupSnap, ownerBlock, targetBlock] = await Promise.all([
      tx.get(conversationRef), tx.get(groupRef),
      tx.get(db.collection('users').doc(uid).collection('blocks').doc(targetUid)),
      tx.get(db.collection('users').doc(targetUid).collection('blocks').doc(uid)),
    ]);
    if (!conversationSnap.exists || !groupSnap.exists) throw new HttpsError('not-found', 'Group not found.');
    const data = conversationSnap.data()!;
    if (data.type !== 'group' || data.ownerId !== uid) throw new HttpsError('permission-denied', 'Only the group owner can add members.');
    const members = Array.isArray(data.members) ? [...data.members] as string[] : [];
    if (members.includes(targetUid)) return;
    if (members.length >= 100) throw new HttpsError('resource-exhausted', 'Group is full.');
    if (ownerBlock.exists || targetBlock.exists) throw new HttpsError('failed-precondition', 'Cannot add a blocked user.');
    members.push(targetUid);
    tx.update(conversationRef, { members, updatedAt: FieldValue.serverTimestamp() });
    tx.update(groupRef, { members });
    tx.set(db.collection('users').doc(targetUid).collection('chats').doc(chatId), {
      conversationId: chatId, type: 'group', title: data.title ?? groupSnap.data()?.title ?? '',
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
  return { added: true };
});


/** Owner can remove a participant; this updates both authoritative membership and index. */
export const removeGroupMember = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId : '';
  const targetUid = typeof request.data?.targetUid === 'string' ? request.data.targetUid : '';
  if (!chatId || !targetUid || targetUid === uid) throw new HttpsError('invalid-argument', 'Invalid group or member.');
  const conversationRef = db.collection('conversations').doc(chatId);
  const groupRef = db.collection('groups').doc(chatId);
  const targetIndex = db.collection('users').doc(targetUid).collection('chats').doc(chatId);
  await db.runTransaction(async (tx) => {
    const [conversationSnap, groupSnap] = await Promise.all([tx.get(conversationRef), tx.get(groupRef)]);
    if (!conversationSnap.exists || !groupSnap.exists) throw new HttpsError('not-found', 'Group not found.');
    const data = conversationSnap.data()!;
    if (data.type !== 'group' || data.ownerId !== uid) throw new HttpsError('permission-denied', 'Only the group owner can remove members.');
    const members = Array.isArray(data.members) ? [...data.members] as string[] : [];
    if (!members.includes(targetUid)) throw new HttpsError('not-found', 'User is not a group member.');
    if (targetUid === data.ownerId) throw new HttpsError('failed-precondition', 'The owner cannot remove themselves.');
    const updated = members.filter((m) => m !== targetUid);
    tx.update(conversationRef, { members: updated, updatedAt: FieldValue.serverTimestamp() });
    tx.update(groupRef, { members: updated });
    tx.delete(targetIndex);
  });
  return { removed: true };
});

/** A participant may leave; ownership transfer is required before the owner can leave. */
export const leaveGroup = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId : '';
  if (!chatId) throw new HttpsError('invalid-argument', 'Group ID is required.');
  const conversationRef = db.collection('conversations').doc(chatId);
  const groupRef = db.collection('groups').doc(chatId);
  const ownIndex = db.collection('users').doc(uid).collection('chats').doc(chatId);
  await db.runTransaction(async (tx) => {
    const [conversationSnap, groupSnap] = await Promise.all([tx.get(conversationRef), tx.get(groupRef)]);
    if (!conversationSnap.exists || !groupSnap.exists) throw new HttpsError('not-found', 'Group not found.');
    const data = conversationSnap.data()!;
    if (data.type !== 'group' || !Array.isArray(data.members) || !data.members.includes(uid))
      throw new HttpsError('permission-denied', 'You are not a member of this group.');
    if (data.ownerId === uid) throw new HttpsError('failed-precondition', 'Transfer ownership before leaving.');
    const updated = (data.members as string[]).filter((m) => m !== uid);
    tx.update(conversationRef, { members: updated, updatedAt: FieldValue.serverTimestamp() });
    tx.update(groupRef, { members: updated });
    tx.delete(ownIndex);
  });
  return { left: true };
});

/** Toggle one reaction per user and emoji. Admin SDK writes bypass client rules. */
export const toggleReaction = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId : '';
  const messageId = typeof request.data?.messageId === 'string' ? request.data.messageId : '';
  const emoji = typeof request.data?.emoji === 'string' ? request.data.emoji : '';
  if (!chatId || !messageId || !emoji || emoji.length > 16) throw new HttpsError('invalid-argument', 'Invalid reaction.');
  const conversationRef = db.collection('conversations').doc(chatId);
  const messageRef = conversationRef.collection('messages').doc(messageId);
  const reactionRef = messageRef.collection('reactions').doc(uid);
  await db.runTransaction(async (tx) => {
    const [conversationSnap, messageSnap, reactionSnap] = await Promise.all([tx.get(conversationRef), tx.get(messageRef), tx.get(reactionRef)]);
    if (!conversationSnap.exists || !messageSnap.exists) throw new HttpsError('not-found', 'Message not found.');
    if (!(conversationSnap.data()?.members as string[] | undefined)?.includes(uid)) throw new HttpsError('permission-denied', 'Not a member.');
    const previous = reactionSnap.data()?.emoji;
    if (previous === emoji) tx.delete(reactionRef);
    else tx.set(reactionRef, { uid, emoji, updatedAt: FieldValue.serverTimestamp() });
  });
  return { updated: true };
});

/** Server-authoritative text edit with a 15-minute window. */
export const editMessage = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId : '';
  const messageId = typeof request.data?.messageId === 'string' ? request.data.messageId : '';
  const text = typeof request.data?.text === 'string' ? request.data.text.trim() : '';
  if (!chatId || !messageId || !text || text.length > 4000) throw new HttpsError('invalid-argument', 'Text must be 1–4,000 characters.');
  const messageRef = db.collection('conversations').doc(chatId).collection('messages').doc(messageId);
  await db.runTransaction(async (tx) => {
    const [chat, msg] = await Promise.all([tx.get(db.collection('conversations').doc(chatId)), tx.get(messageRef)]);
    if (!chat.exists || !msg.exists) throw new HttpsError('not-found', 'Message not found.');
    if (!(chat.data()?.members as string[] | undefined)?.includes(uid)) throw new HttpsError('permission-denied', 'Not a participant.');
    const data = msg.data()!;
    if (data.senderId !== uid) throw new HttpsError('permission-denied', 'Only the author can edit.');
    if (data.deletedAt) throw new HttpsError('failed-precondition', 'Deleted messages cannot be edited.');
    const created = data.createdAt?.toDate?.();
    if (!created || Date.now() - created.getTime() > 15 * 60 * 1000) throw new HttpsError('failed-precondition', 'Edit window expired.');
    tx.update(messageRef, { text, editedAt: FieldValue.serverTimestamp() });
  });
  return { edited: true };
});

/** Soft-delete message content for all conversation members. */
export const deleteMessage = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId : '';
  const messageId = typeof request.data?.messageId === 'string' ? request.data.messageId : '';
  if (!chatId || !messageId) throw new HttpsError('invalid-argument', 'Message identifiers are required.');
  const messageRef = db.collection('conversations').doc(chatId).collection('messages').doc(messageId);
  await db.runTransaction(async (tx) => {
    const [chat, msg] = await Promise.all([tx.get(db.collection('conversations').doc(chatId)), tx.get(messageRef)]);
    if (!chat.exists || !msg.exists) throw new HttpsError('not-found', 'Message not found.');
    if (!(chat.data()?.members as string[] | undefined)?.includes(uid)) throw new HttpsError('permission-denied', 'Not a participant.');
    if (msg.data()?.senderId !== uid) throw new HttpsError('permission-denied', 'Only the author can delete.');
    tx.update(messageRef, { text: '', deletedAt: FieldValue.serverTimestamp() });
  });
  return { deleted: true };
});

/** Forward a text message as a new authored message in a destination chat. */
export const forwardTextMessage = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const sourceChatId = typeof request.data?.sourceConversationId === 'string' ? request.data.sourceConversationId : '';
  const sourceMessageId = typeof request.data?.sourceMessageId === 'string' ? request.data.sourceMessageId : '';
  const targetChatId = typeof request.data?.targetConversationId === 'string' ? request.data.targetConversationId : '';
  if (!sourceChatId || !sourceMessageId || !targetChatId) throw new HttpsError('invalid-argument', 'Conversation and message IDs are required.');
  if (sourceChatId === targetChatId) throw new HttpsError('invalid-argument', 'Choose a different destination chat.');
  const sourceRef = db.collection('conversations').doc(sourceChatId);
  const targetRef = db.collection('conversations').doc(targetChatId);
  const sourceMsgRef = sourceRef.collection('messages').doc(sourceMessageId);
  const newMsgRef = targetRef.collection('messages').doc();
  await db.runTransaction(async (tx) => {
    const [sourceChat, targetChat, sourceMsg] = await Promise.all([tx.get(sourceRef), tx.get(targetRef), tx.get(sourceMsgRef)]);
    if (!sourceChat.exists || !targetChat.exists || !sourceMsg.exists) throw new HttpsError('not-found', 'Source or destination not found.');
    if (!(sourceChat.data()?.members as string[] | undefined)?.includes(uid) || !(targetChat.data()?.members as string[] | undefined)?.includes(uid)) throw new HttpsError('permission-denied', 'You must belong to both conversations.');
    const original = sourceMsg.data()!;
    if (original.senderId !== uid && (original.deletedAt || original.text === '')) throw new HttpsError('failed-precondition', 'This message cannot be forwarded.');
    if (typeof original.text !== 'string' || original.text.length === 0 || original.text.length > 4000) throw new HttpsError('failed-precondition', 'Only non-empty text messages can be forwarded currently.');
    tx.create(newMsgRef, { senderId: uid, text: original.text, forwarded: true, createdAt: FieldValue.serverTimestamp(), status: 'sent' });
    tx.update(targetRef, { lastMessage: original.text.slice(0, 160), lastSenderId: uid, updatedAt: FieldValue.serverTimestamp() });
    tx.set(db.collection('users').doc(uid).collection('chats').doc(targetChatId), { conversationId: targetChatId, lastMessage: original.text.slice(0, 160), updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  });
  return { forwarded: true, messageId: newMsgRef.id };
});


/** Transfer group ownership to an existing member atomically. */
export const transferGroupOwnership = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId : '';
  const targetUid = typeof request.data?.targetUid === 'string' ? request.data.targetUid : '';
  if (!chatId || !targetUid || targetUid === uid) throw new HttpsError('invalid-argument', 'Invalid group or owner.');
  const conversationRef = db.collection('conversations').doc(chatId);
  const groupRef = db.collection('groups').doc(chatId);
  await db.runTransaction(async (tx) => {
    const [conversationSnap, groupSnap] = await Promise.all([tx.get(conversationRef), tx.get(groupRef)]);
    if (!conversationSnap.exists || !groupSnap.exists) throw new HttpsError('not-found', 'Group not found.');
    const data = conversationSnap.data()!;
    const members = Array.isArray(data.members) ? data.members as string[] : [];
    if (data.type !== 'group' || data.ownerId !== uid) throw new HttpsError('permission-denied', 'Only the owner can transfer ownership.');
    if (!members.includes(targetUid)) throw new HttpsError('failed-precondition', 'New owner must already be a member.');
    tx.update(conversationRef, { ownerId: targetUid, updatedAt: FieldValue.serverTimestamp() });
    tx.update(groupRef, { ownerId: targetUid, previousOwnerId: uid, ownershipTransferredAt: FieldValue.serverTimestamp() });
  });
  return { transferred: true, ownerId: targetUid };
});

/** One-time QR quick-add invitations. Tokens are opaque, expiring and consumed atomically. */
import { randomBytes } from 'node:crypto';
export const createQuickAddInvite = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const minutes = Math.max(1, Math.min(30, Number(request.data?.minutes) || 10));
  const token = randomBytes(32).toString('hex');
  await db.collection('quickAddInvites').doc(token).set({
    ownerUid: request.auth.uid, createdAt: FieldValue.serverTimestamp(),
    expiresAt: new Date(Date.now() + minutes * 60_000), consumed: false,
  });
  return { token, expiresAt: Date.now() + minutes * 60_000 };
});

export const acceptQuickAddInvite = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const token = typeof request.data?.token === 'string' ? request.data.token.trim() : '';
  if (!/^[a-f0-9]{64}$/.test(token)) throw new HttpsError('invalid-argument', 'Invalid invite token.');
  const inviteRef = db.collection('quickAddInvites').doc(token);
  const caller = request.auth.uid;
  let addedUid = '';
  await db.runTransaction(async (tx) => {
    const invite = await tx.get(inviteRef);
    if (!invite.exists) throw new HttpsError('not-found', 'Invite not found.');
    const data = invite.data()!;
    const owner = data.ownerUid as string;
    if (owner === caller) throw new HttpsError('failed-precondition', 'You cannot add yourself.');
    if (data.consumed || !data.expiresAt || typeof data.expiresAt.toMillis !== 'function' || data.expiresAt.toMillis() <= Date.now())
      throw new HttpsError('deadline-exceeded', 'Invite expired or already used.');
    const [ownerProfile, callerProfile, ownerBlock, callerBlock] = await Promise.all([
      tx.get(db.collection('users').doc(owner)), tx.get(db.collection('users').doc(caller)),
      tx.get(db.collection('users').doc(owner).collection('blocks').doc(caller)),
      tx.get(db.collection('users').doc(caller).collection('blocks').doc(owner)),
    ]);
    if (!ownerProfile.exists || !callerProfile.exists) throw new HttpsError('not-found', 'Profile missing.');
    if (ownerBlock.exists || callerBlock.exists) throw new HttpsError('permission-denied', 'Contact blocked.');
    const ownerName = ownerProfile.data()?.username ?? '';
    const callerName = callerProfile.data()?.username ?? '';
    tx.set(db.collection('users').doc(owner).collection('contacts').doc(caller), {
      uid: caller, username: callerName, addedAt: FieldValue.serverTimestamp(),
    });
    tx.set(db.collection('users').doc(caller).collection('contacts').doc(owner), {
      uid: owner, username: ownerName, addedAt: FieldValue.serverTimestamp(),
    });
    tx.update(inviteRef, { consumed: true, consumedBy: caller, consumedAt: FieldValue.serverTimestamp() });
    addedUid = owner;
  });
  return { added: true, uid: addedUid };
});

/** Add a found username/UID as a contact, recording the username snapshot. */
export const addContactByUid = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const target = typeof request.data?.contactUid === 'string' ? request.data.contactUid : '';
  if (!target || target === uid) throw new HttpsError('invalid-argument', 'Invalid contact.');
  const [a, b, blockA, blockB] = await Promise.all([
    db.collection('users').doc(uid).get(), db.collection('users').doc(target).get(),
    db.collection('users').doc(uid).collection('blocks').doc(target).get(),
    db.collection('users').doc(target).collection('blocks').doc(uid).get(),
  ]);
  if (!a.exists || !b.exists) throw new HttpsError('not-found', 'Profile not found.');
  if (blockA.exists || blockB.exists) throw new HttpsError('permission-denied', 'Contact blocked.');
  await db.collection('users').doc(uid).collection('contacts').doc(target).set({
    uid: target, username: b.data()?.username ?? '', addedAt: FieldValue.serverTimestamp(),
  }, { merge: true });
  return { added: true };
});


/** Remove a contact owned by the caller, including stored username-change alerts. */
export const removeContact = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const target = typeof request.data?.contactUid === 'string' ? request.data.contactUid.trim() : '';
  if (!target || target === uid) throw new HttpsError('invalid-argument', 'Invalid contact.');
  const contactRef = db.collection('users').doc(uid).collection('contacts').doc(target);
  const contactSnap = await contactRef.get();
  if (!contactSnap.exists) return { removed: false };
  const alerts = await contactRef.collection('usernameChanges').get();
  const batch = db.batch();
  alerts.docs.forEach((doc) => batch.delete(doc.ref));
  batch.delete(contactRef);
  await batch.commit();
  return { removed: true };
});

export const acknowledgeContactUsername = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const target = typeof request.data?.contactUid === 'string' ? request.data.contactUid : '';
  const username = typeof request.data?.username === 'string' ? request.data.username.trim().toLowerCase() : '';
  if (!target || !/^[a-z0-9_]{3,24}$/.test(username)) throw new HttpsError('invalid-argument', 'Invalid contact update.');
  const contactRef = db.collection('users').doc(uid).collection('contacts').doc(target);
  const profile = await db.collection('users').doc(target).get();
  if (!profile.exists || profile.data()?.username !== username) throw new HttpsError('failed-precondition', 'Username is not current.');
  const contact = await contactRef.get();
  if (!contact.exists) throw new HttpsError('permission-denied', 'Not a contact.');
  await contactRef.update({ username, usernameAcknowledgedAt: FieldValue.serverTimestamp() });
  return { acknowledged: true };
});


/** Username change keeps stable UID identity and records a change event for contacts.
 * Former username aliases stay reserved to reduce impersonation/reassignment risk. */
export const changeUsername = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const raw = typeof request.data?.username === 'string' ? request.data.username : '';
  const username = raw.trim().toLowerCase();
  if (!/^[a-z0-9_]{3,24}$/.test(username)) throw new HttpsError('invalid-argument', 'Username must be 3–24 characters.');
  if (/^(admin|support|system|dejavu|de_javu)$/.test(username)) throw new HttpsError('invalid-argument', 'This username is reserved.');
  const userRef = db.collection('users').doc(uid);
  const newNameRef = db.collection('usernames').doc(username);
  const oldNameRefHolder = db.collection('usernameHistory').doc(uid);
  let previous = '';
  await db.runTransaction(async (tx) => {
    const [userSnap, newNameSnap] = await Promise.all([tx.get(userRef), tx.get(newNameRef)]);
    if (!userSnap.exists) throw new HttpsError('not-found', 'Profile not found.');
    previous = String(userSnap.data()?.username ?? '');
    if (previous === username) return;
    if (newNameSnap.exists && newNameSnap.data()?.uid !== uid) throw new HttpsError('already-exists', 'Username is taken.');
    tx.set(newNameRef, { uid, username, createdAt: FieldValue.serverTimestamp() });
    tx.set(userRef, { username, usernameUpdatedAt: FieldValue.serverTimestamp() }, { merge: true });
    tx.set(oldNameRefHolder, { uid, previousUsername: previous, currentUsername: username, changedAt: FieldValue.serverTimestamp() }, { merge: true });
  });
  if (previous && previous !== username) {
    const contacts = await userRef.collection('contacts').limit(200).get();
    const batch = db.batch();
    contacts.docs.forEach((doc) => {
      batch.set(doc.ref.collection('usernameChanges').doc(), { uid, previousUsername: previous, newUsername: username, createdAt: FieldValue.serverTimestamp(), acknowledged: false });
    });
    if (!contacts.empty) await batch.commit();
  }
  return { username, previousUsername: previous };
});


export const acknowledgeUsernameChangeEvent = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const target = typeof request.data?.contactUid === 'string' ? request.data.contactUid : '';
  const changeId = typeof request.data?.changeId === 'string' ? request.data.changeId : '';
  if (!target || !changeId) throw new HttpsError('invalid-argument', 'Contact and event are required.');
  const contactRef = db.collection('users').doc(uid).collection('contacts').doc(target);
  const eventRef = contactRef.collection('usernameChanges').doc(changeId);
  await db.runTransaction(async (tx) => {
    const [contact, event] = await Promise.all([tx.get(contactRef), tx.get(eventRef)]);
    if (!contact.exists || !event.exists || event.data()?.uid !== target) throw new HttpsError('not-found', 'Change event not found.');
    tx.update(eventRef, { acknowledged: true, acknowledgedAt: FieldValue.serverTimestamp() });
    tx.update(contactRef, { username: event.data()?.newUsername, usernameAcknowledgedAt: FieldValue.serverTimestamp() });
  });
  return { acknowledged: true };
});

/** Server-authoritative reply creation. Replies are new messages with validated references. */
export const replyToMessage = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId.trim() : '';
  const messageId = typeof request.data?.messageId === 'string' ? request.data.messageId.trim() : '';
  const text = typeof request.data?.text === 'string' ? request.data.text.trim() : '';
  if (!chatId || !messageId || !text || text.length > 4000) throw new HttpsError('invalid-argument', 'Invalid reply.');
  const chatRef = db.collection('conversations').doc(chatId);
  const originalRef = chatRef.collection('messages').doc(messageId);
  const replyRef = chatRef.collection('messages').doc();
  await db.runTransaction(async (tx) => {
    const [chat, original] = await Promise.all([tx.get(chatRef), tx.get(originalRef)]);
    if (!chat.exists || !original.exists) throw new HttpsError('not-found', 'Message not found.');
    const members = chat.data()?.members as string[] | undefined;
    if (!members?.includes(uid)) throw new HttpsError('permission-denied', 'Not a participant.');
    const source = original.data()!;
    if (source.deletedAt || source.deleted === true) throw new HttpsError('failed-precondition', 'Cannot reply to a deleted message.');
    tx.create(replyRef, { id: replyRef.id, senderId: uid, text, replyToMessageId: messageId,
      replyToText: typeof source.text === 'string' ? source.text.slice(0, 300) : '[media]',
      replyToSenderId: source.senderId ?? null, createdAt: FieldValue.serverTimestamp(), deleted: false });
    tx.update(chatRef, { lastMessage: text.slice(0,160), lastSenderId: uid, updatedAt: FieldValue.serverTimestamp() });
  });
  return { messageId: replyRef.id };
});

/** Pin state is stored on the message and only group owners/admins or members of a 1:1 can pin. */
export const setMessagePinned = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId.trim() : '';
  const messageId = typeof request.data?.messageId === 'string' ? request.data.messageId.trim() : '';
  const pinned = request.data?.pinned === true;
  if (!chatId || !messageId) throw new HttpsError('invalid-argument', 'Message identifiers are required.');
  const chatRef = db.collection('conversations').doc(chatId);
  const msgRef = chatRef.collection('messages').doc(messageId);
  await db.runTransaction(async (tx) => {
    const [chat, msg] = await Promise.all([tx.get(chatRef), tx.get(msgRef)]);
    if (!chat.exists || !msg.exists) throw new HttpsError('not-found', 'Message not found.');
    const data = chat.data()!;
    if (!(data.members as string[] | undefined)?.includes(uid)) throw new HttpsError('permission-denied', 'Not a member.');
    if (data.type === 'group' && data.ownerId !== uid) throw new HttpsError('permission-denied', 'Group owner approval is required for pins.');
    tx.update(msgRef, { pinned, pinnedBy: pinned ? uid : null, pinnedAt: pinned ? FieldValue.serverTimestamp() : null });
  });
  return { pinned };
});

/** Report intake callable, with membership and target/message consistency validation. */
export const submitMessageReport = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const uid = request.auth.uid;
  const targetUid = typeof request.data?.targetUid === 'string' ? request.data.targetUid.trim() : '';
  const reason = typeof request.data?.reason === 'string' ? request.data.reason : '';
  const chatId = typeof request.data?.conversationId === 'string' ? request.data.conversationId.trim() : '';
  const messageId = typeof request.data?.messageId === 'string' ? request.data.messageId.trim() : '';
  const details = typeof request.data?.details === 'string' ? request.data.details.trim() : '';
  if (!targetUid || targetUid === uid || !['spam','harassment','impersonation','scam','other'].includes(reason) || details.length > 1000)
    throw new HttpsError('invalid-argument', 'Invalid report.');
  if (chatId) {
    const chat = await db.collection('conversations').doc(chatId).get();
    if (!chat.exists || !(chat.data()?.members as string[] | undefined)?.includes(uid) || !(chat.data()?.members as string[] | undefined)?.includes(targetUid))
      throw new HttpsError('permission-denied', 'Report conversation is invalid.');
    if (messageId) {
      const msg = await chat.ref.collection('messages').doc(messageId).get();
      if (!msg.exists || msg.data()?.senderId !== targetUid) throw new HttpsError('failed-precondition', 'Reported message does not match the target.');
    }
  }
  await db.collection('reports').add({ reporterUid: uid, targetUid, reason, details: details || null,
    conversationId: chatId || null, messageId: messageId || null, createdAt: FieldValue.serverTimestamp(), status: 'submitted' });
  return { submitted: true };
});


/** Create private chat indexes for every participant when a direct conversation is created. */
export const indexDirectConversation = onDocumentCreated('conversations/{conversationId}', async (event) => {
  const snap = event.data;
  if (!snap) return;
  const data = snap.data();
  if (data.type !== 'direct' || !Array.isArray(data.members) || data.members.length !== 2) return;
  const members = data.members.filter((m: unknown) => typeof m === 'string');
  if (members.length !== 2) return;
  const id = event.params.conversationId;
  const batch = db.batch();
  for (const uid of members) {
    batch.set(db.collection('users').doc(uid).collection('chats').doc(id), {
      conversationId: id, type: 'direct', title: 'Chat', updatedAt: FieldValue.serverTimestamp()
    }, { merge: true });
  }
  await batch.commit();
});


/** Export only the signed-in owner's planning records for an explicit private
 * Ask Wanimoo training run. The callable does not write data or start training.
 * Location, document IDs, and account identifiers are intentionally excluded. */
export const exportAskWanimooPlans = onCall({ enforceAppCheck: false }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  if (request.data?.confirmTrainingData !== true) {
    throw new HttpsError('failed-precondition', 'Explicitly confirm use of your plans for private AI training.');
  }
  const uid = request.auth.uid;
  // Read one extra record so the UI can accurately warn when an export is capped.
  const snapshot = await db.collection('users').doc(uid)
    .collection('futurePlans').limit(501).get();
  const truncated = snapshot.size > 500;
  const plans = snapshot.docs.slice(0, 500).map((doc) => {
    const data = doc.data();
    const safe: Record<string, unknown> = {};
    for (const key of ['title', 'category', 'description', 'status', 'progress',
      'lengthMetres', 'widthMetres', 'areaSqMetres']) {
      const value = data[key];
      if (typeof value === 'string' || typeof value === 'number') safe[key] = value;
    }
    return safe;
  });
  return {
    schemaVersion: 1,
    purpose: 'private_owner_training_export',
    plans,
    truncated,
  };
});

/**
 * First live Ask Wanimoo planning assistant.
 * This is a deterministic, owner-scoped planning engine, not the trained
 * PyTorch language model. It never reads another user's data or chat messages.
 */
export const askBenson = onCall({ enforceAppCheck: false, timeoutSeconds: 30 }, async (request) => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to use Ask Wanimoo.');
  const message = typeof request.data?.message === 'string' ? request.data.message.trim() : '';
  if (!message || message.length > 2000) throw new HttpsError('invalid-argument', 'Enter a question of 1–2,000 characters.');
  const userRef = db.collection('users').doc(request.auth.uid);
  const [plansSnap, notesSnap] = await Promise.all([
    userRef.collection('futurePlans').limit(40).get(),
    userRef.collection('planNotes').limit(20).get(),
  ]);
  const rawRecords: Array<Record<string, unknown>> = [
    ...plansSnap.docs.map((doc) => ({ ...doc.data(), recordType: 'plan' })),
    ...notesSnap.docs.map((doc) => ({ ...doc.data(), recordType: 'note' })),
  ];
  const records = rawRecords.map((item) => ({
    title: typeof item['title'] === 'string' ? item['title'] : 'Untitled',
    category: typeof item['category'] === 'string' ? item['category'] : 'General',
    description: typeof item['description'] === 'string' ? item['description'] : (typeof item['body'] === 'string' ? item['body'] : ''),
    status: typeof item['status'] === 'string' ? item['status'] : 'not specified',
    progress: typeof item['progress'] === 'number' ? item['progress'] : null,
  }));
  const q = message.toLowerCase();
  const dimensions = message.match(/(\d+(?:\.\d+)?)\s*(?:m|metres?|meters?)?\s*(?:by|x|×)\s*(\d+(?:\.\d+)?)/i);
  let answer: string;
  if (dimensions) {
    const length = Number(dimensions[1]);
    const width = Number(dimensions[2]);
    const area = length * width;
    answer = `Rectangular plot area: ${length} m × ${width} m = ${area.toLocaleString('en-US', { maximumFractionDigits: 2 })} m² (about ${(area / 10000).toLocaleString('en-US', { maximumFractionDigits: 4 })} hectares). This assumes a rectangle; irregular boundaries need a survey.`;
  } else if (/summari[sz]|my plans|what have i saved|current projects|list.*plans/.test(q)) {
    answer = records.length
      ? `I found ${records.length} saved items in your private Dejavu workspace:\n\n${records.slice(0, 12).map((r, i) => `${i + 1}. ${r.title} — ${r.category}; status: ${r.status}${r.progress === null ? '' : `; progress: ${r.progress}%`}\n${r.description.slice(0, 180)}`).join('\n\n')}`
      : 'Your private workspace has no saved projects or notebook pages yet. Add a project or write a plan, then ask me to review it.';
  } else if (/prioriti|next step|what should i do|where.*start|organis/.test(q)) {
    const active = records.filter((r) => !/complete|done|finished/i.test(r.status));
    answer = active.length
      ? `Suggested next actions based on your saved records:\n\n${active.slice(0, 8).map((r, i) => `${i + 1}. ${r.title}: confirm the goal, resources, budget and one measurable next action.`).join('\n')}\n\nPrioritise the item with the nearest deadline or the one blocking other work.`
      : 'I could not find active plans to prioritise. Save your current projects and deadlines, then ask again.';
  } else if (/budget|cost|spend|money|estimate/.test(q)) {
    answer = 'I can organise a budget, but need itemised costs to calculate a reliable total. Record each item, quantity, unit price and supplier in your Plans Notebook, then ask me to review the budget.';
  } else if (/plant|crop|farm|harvest/.test(q)) {
    const farm = records.filter((r) => /plant|farm|crop|agri/i.test(r.category + ' ' + r.title + ' ' + r.description));
    answer = farm.length
      ? `Your farming-related records:\n\n${farm.slice(0, 8).map((r) => `• ${r.title}: ${r.description.slice(0, 220)}`).join('\n')}\n\nFor a stronger crop plan, record variety, plot area, planting date, spacing, water access and harvest window.`
      : 'No farming plan is saved yet. Tell me the crop, plot area, season and water access, or save those details in your notebook.';
  } else {
    answer = `I can currently calculate rectangular plot areas, review your saved plans, suggest next actions and help structure project or farming budgets. I checked ${records.length} records in your private workspace.\n\nThis is Ask Wanimoo's early planning engine. The separately trained from-scratch language model is not connected yet.`;
  }
  return { answer, mode: 'planner_assistant_v1', modelStatus: 'trained_model_not_connected', recordsChecked: records.length };
});
