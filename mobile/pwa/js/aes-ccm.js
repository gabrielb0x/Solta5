/**
 * AES-CCM (RFC 3610 / NIST SP800-38C) over WebCrypto SubtleCrypto.
 *
 * SubtleCrypto cannot do CCM natively (only GCM/CBC/CTR) — but CCM is built
 * from CBC-MAC (for the tag) and CTR (for masking the tag + encrypting the
 * data), and SubtleCrypto has both primitives. There is no custom AES-block
 * implementation — this lowers the risk of subtle bugs compared to hand-rolled AES.
 *
 * Limitations (sufficient for the scooter protocol, see dreame_auth.py):
 *   - nonce is strictly 12 bytes (=> L=3, length field q=3 bytes, message limit 16 MiB);
 *   - no associated data (Adata=0) — the protocol does not use it;
 *   - tagLength is parameterized (the protocol uses 4 bytes, not the default 16).
 *
 * Compatibility verified byte-for-byte against Python `cryptography.AESCCM`
 * (see mobile/test/ccm_vectors.*).
 */

function concatBytes(...arrs) {
  const len = arrs.reduce((s, a) => s + a.length, 0);
  const out = new Uint8Array(len);
  let off = 0;
  for (const a of arrs) { out.set(a, off); off += a.length; }
  return out;
}

function zeroPad16(data) {
  const rem = data.length % 16;
  if (rem === 0) return data;
  return concatBytes(data, new Uint8Array(16 - rem));
}

async function importKey(subtle, rawKey, name) {
  return subtle.importKey("raw", rawKey, { name }, false, ["encrypt"]);
}

/** B0 (first CBC-MAC block) — flags || nonce || q(plaintext length, L bytes BE). */
function buildB0(nonce, L, M, plaintextLen) {
  const flags = (((M - 2) / 2) << 3) | (L - 1); // Adata=0 => do not set the high bit 0x40
  const q = new Uint8Array(L);
  let n = plaintextLen;
  for (let i = L - 1; i >= 0; i--) { q[i] = n & 0xff; n = Math.floor(n / 256); }
  return concatBytes(new Uint8Array([flags]), nonce, q);
}

/** A0 (first CTR counter block) — flags' || nonce || 0..0 (L bytes). */
function buildA0(nonce, L) {
  const flagsA = L - 1;
  return concatBytes(new Uint8Array([flagsA]), nonce, new Uint8Array(L));
}

async function cbcMac(subtle, rawKey, B0, paddedPlaintext) {
  const cbcKey = await importKey(subtle, rawKey, "AES-CBC");
  const macInput = concatBytes(B0, paddedPlaintext);
  const iv0 = new Uint8Array(16);
  const out = new Uint8Array(await subtle.encrypt({ name: "AES-CBC", iv: iv0 }, cbcKey, macInput));
  // WebCrypto's AES-CBC always adds PKCS7 padding (one more block), even if
  // the input is already a multiple of 16 B — so the real CBC-MAC is the
  // SECOND-TO-LAST output block, not the last (the CBC chain runs forward; the
  // extra padding block does not affect the ciphertext of already-computed blocks).
  return out.slice(out.length - 32, out.length - 16);
}

async function ctrKeystream(subtle, rawKey, A0, L, totalBytes) {
  const ctrKey = await importKey(subtle, rawKey, "AES-CTR");
  const dummy = new Uint8Array(totalBytes);
  return new Uint8Array(await subtle.encrypt(
    { name: "AES-CTR", counter: A0, length: L * 8 }, ctrKey, dummy));
}

/**
 * CCM encryption. Returns Uint8Array(ciphertext || tag), like
 * Python `AESCCM(key, tag_length=M).encrypt(nonce, plaintext, None)`.
 */
export async function ccmEncrypt(rawKey, nonce, plaintext, tagLength = 4, subtle = crypto.subtle) {
  if (nonce.length !== 12) throw new Error("ccmEncrypt: nonce must be 12 bytes");
  const L = 15 - nonce.length; // = 3
  const M = tagLength;

  const B0 = buildB0(nonce, L, M, plaintext.length);
  const macFull = await cbcMac(subtle, rawKey, B0, zeroPad16(plaintext));
  const T = macFull.slice(0, M);

  const A0 = buildA0(nonce, L);
  const ks = await ctrKeystream(subtle, rawKey, A0, L, 16 + zeroPad16(plaintext).length);
  const S0 = ks.slice(0, 16);
  const Srest = ks.slice(16, 16 + plaintext.length);

  const U = new Uint8Array(M);
  for (let i = 0; i < M; i++) U[i] = T[i] ^ S0[i];

  const ct = new Uint8Array(plaintext.length);
  for (let i = 0; i < plaintext.length; i++) ct[i] = plaintext[i] ^ Srest[i];

  return concatBytes(ct, U);
}

/**
 * CCM decryption with tag verification. Returns Uint8Array(plaintext) or
 * null on an invalid tag (analogous to InvalidTag in Python).
 */
export async function ccmDecrypt(rawKey, nonce, ctAndTag, tagLength = 4, subtle = crypto.subtle) {
  if (nonce.length !== 12) throw new Error("ccmDecrypt: nonce must be 12 bytes");
  const L = 15 - nonce.length;
  const M = tagLength;
  if (ctAndTag.length < M) return null;
  const ct = ctAndTag.slice(0, ctAndTag.length - M);
  const tag = ctAndTag.slice(ctAndTag.length - M);

  const A0 = buildA0(nonce, L);
  const ks = await ctrKeystream(subtle, rawKey, A0, L, 16 + zeroPad16(ct).length);
  const S0 = ks.slice(0, 16);
  const Srest = ks.slice(16, 16 + ct.length);
  const pt = new Uint8Array(ct.length);
  for (let i = 0; i < ct.length; i++) pt[i] = ct[i] ^ Srest[i];

  const B0 = buildB0(nonce, L, M, pt.length);
  const macFull = await cbcMac(subtle, rawKey, B0, zeroPad16(pt));
  const Tcomputed = macFull.slice(0, M);

  let ok = true;
  for (let i = 0; i < M; i++) {
    if ((Tcomputed[i] ^ S0[i]) !== tag[i]) ok = false;
  }
  return ok ? pt : null;
}
