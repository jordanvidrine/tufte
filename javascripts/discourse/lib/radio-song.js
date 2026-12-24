// The user's own song for the radio (radio.js). It stays in their browser: a
// file is too large for the key-value store, so it has a database to itself.
const NAME = "tufte-radio";
const STORE = "songs";
const KEY = "song";

function settle(request) {
  return new Promise((resolve, reject) => {
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
}

async function withStore(mode, use) {
  const opening = indexedDB.open(NAME, 1);
  opening.onupgradeneeded = () => opening.result.createObjectStore(STORE);
  const database = await settle(opening);
  try {
    return await settle(
      use(database.transaction(STORE, mode).objectStore(STORE))
    );
  } finally {
    database.close();
  }
}

/**
 * Keeps a song, in place of any before it.
 *
 * @param {File} file
 */
export async function saveSong(file) {
  await withStore("readwrite", (store) => store.put(file, KEY));
}

/** @returns {Promise<Blob | null>} Nothing too where the browser keeps none. */
export async function loadSong() {
  try {
    return (await withStore("readonly", (store) => store.get(KEY))) ?? null;
  } catch {
    return null;
  }
}
