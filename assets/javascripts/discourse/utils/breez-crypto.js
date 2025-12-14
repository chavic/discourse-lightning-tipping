const encoder = new TextEncoder();
const decoder = new TextDecoder();

/**
 * Encrypts a mnemonic with AES-GCM using a key derived from the passphrase.
 *
 * @param {string} mnemonic
 * @param {string} passphrase
 * @returns {Promise<{ ciphertext: string, iv: string, salt: string }>}
 */
export async function encryptMnemonic(mnemonic, passphrase) {
  ensureWebCrypto();

  const salt = crypto.getRandomValues(new Uint8Array(16));
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const key = await deriveKey(passphrase, salt);
  const encrypted = await crypto.subtle.encrypt(
    { name: "AES-GCM", iv },
    key,
    encoder.encode(mnemonic.trim())
  );

  return {
    ciphertext: toBase64(encrypted),
    iv: toBase64(iv),
    salt: toBase64(salt),
  };
}

/**
 * Decrypts an encrypted mnemonic payload with the provided passphrase.
 *
 * @param {{ ciphertext: string, iv: string, salt: string }} payload
 * @param {string} passphrase
 * @returns {Promise<string>}
 */
export async function decryptMnemonic(payload, passphrase) {
  ensureWebCrypto();

  const key = await deriveKey(passphrase, fromBase64(payload.salt));
  const decrypted = await crypto.subtle.decrypt(
    { name: "AES-GCM", iv: fromBase64(payload.iv) },
    key,
    fromBase64(payload.ciphertext)
  );

  return decoder.decode(decrypted);
}

/**
 * Generates a BIP-39 mnemonic using the English wordlist.
 *
 * @returns {Promise<string>}
 */
export async function generateMnemonic() {
  const { generateMnemonic: generateMnemonicFromWordlist } = await import("@scure/bip39");
  const { wordlist } = await import("@scure/bip39/wordlists/english");
  return generateMnemonicFromWordlist(wordlist);
}

async function deriveKey(passphrase, salt) {
  const keyMaterial = await crypto.subtle.importKey(
    "raw",
    encoder.encode(passphrase),
    "PBKDF2",
    false,
    ["deriveKey"]
  );

  return crypto.subtle.deriveKey(
    { name: "PBKDF2", hash: "SHA-256", iterations: 250000, salt },
    keyMaterial,
    { name: "AES-GCM", length: 256 },
    false,
    ["encrypt", "decrypt"]
  );
}

function ensureWebCrypto() {
  if (!crypto?.subtle) {
    throw new Error("WebCrypto is unavailable in this browser.");
  }
}

function toBase64(buffer) {
  return btoa(String.fromCharCode(...new Uint8Array(buffer)));
}

function fromBase64(encoded) {
  return Uint8Array.from(atob(encoded), (c) => c.charCodeAt(0));
}
