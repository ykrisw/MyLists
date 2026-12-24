const DATABASE = "mylists.offline";
const STORE = "users";

function openDatabase() {
  return new Promise((resolve, reject) => {
    const request = indexedDB.open(DATABASE, 1);
    request.onupgradeneeded = () => request.result.createObjectStore(STORE);
    request.onerror = () => reject(request.error);
    request.onsuccess = () => resolve(request.result);
  });
}

export class ShoppingCache {
  constructor(user) {
    this.user = user;
  }

  async transaction(update) {
    // Open per transaction so another tab can upgrade or clear the database.
    const db = await openDatabase();
    try {
      return await new Promise((resolve, reject) => {
        const tx = update
          ? db.transaction(STORE, "readwrite", {durability: "strict"})
          : db.transaction(STORE, "readonly");
        const store = tx.objectStore(STORE);
        const read = store.get(this.user);
        let state;
        let updateError;
        tx.oncomplete = () => resolve(state);
        tx.onabort = () => reject(updateError ?? tx.error ?? new Error("Local transaction aborted"));
        read.onsuccess = () => {
          try {
            state = read.result ?? {snapshot: null, pending: [], conflicts: 0, generation: 0};
            if (update && update(state)) {
              state.generation += 1;
              store.put(state, this.user);
            }
          } catch (error) {
            updateError = error;
            tx.abort();
          }
        };
      });
    } finally {
      db.close();
    }
  }

  read() {
    return this.transaction();
  }

  save(snapshot, previousInstance = snapshot.instance) {
    return this.transaction(state => {
      const current = state.snapshot?.instance;
      // A response from a previous installation can arrive after another tab
      // has already accepted the new installation.
      if (current && current !== previousInstance && current !== snapshot.instance) return false;
      return acceptSnapshot(state, snapshot);
    });
  }

  enqueue(args, instance) {
    // randomUUID requires a secure context. getRandomValues also works over HTTP.
    const bytes = crypto.getRandomValues(new Uint8Array(16));
    const operation = Array.from(bytes, byte => byte.toString(16).padStart(2, "0")).join("");
    return this.transaction(state => {
      if (state.snapshot?.instance !== instance) return false;
      state.pending.push({...args, instance, operation});
      return true;
    });
  }

  acknowledge(operation, {data, outcome}) {
    return this.transaction(state => {
      if (state.pending[0]?.operation !== operation) return false;
      if (state.snapshot?.instance === data.instance) acceptSnapshot(state, data);
      state.pending.shift();
      if (outcome === "missing") state.conflicts += 1;
      return true;
    });
  }

  clearConflicts() {
    return this.transaction(state => {
      if (!state.conflicts) return false;
      state.conflicts = 0;
      return true;
    });
  }
}

function acceptSnapshot(state, snapshot) {
  if (state.snapshot?.instance === snapshot.instance && state.snapshot.revision >= snapshot.revision) {
    return false;
  }
  if (state.snapshot?.instance !== snapshot.instance) {
    state.pending = [];
    state.conflicts = 0;
  }
  state.snapshot = snapshot;
  return true;
}

export function shoppingView({snapshot, pending}) {
  if (!snapshot || !pending.length) return snapshot;
  const tabs = snapshot.tabs.map(tab => ({...tab, queue: [...tab.queue]}));
  for (const operation of pending) {
    if (operation.instance !== snapshot.instance) continue;
    const tab = tabs.find(tab => tab.id === operation.tab);
    if (!tab) continue;
    if (operation.target) {
      applyReorder(tabs, tab, operation);
      continue;
    }
    if (!tab.items.some(item => item.id === operation.item)) continue;
    const index = tab.queue.indexOf(operation.item);
    if (operation.selected && index === -1) tab.queue.push(operation.item);
    if (!operation.selected && index !== -1) tab.queue.splice(index, 1);
  }
  return {...snapshot, tabs};
}


function moveRelative(values, source, target, after) {
  const index = values.indexOf(source);
  if (source === target || index === -1 || !values.includes(target)) return;
  values.splice(index, 1);
  values.splice(values.indexOf(target) + Number(after), 0, source);
}

function applyReorder(tabs, tab, {item, target, after, buy}) {
  if (!item) {
    moveRelative(tabs, tab, tabs.find(candidate => candidate.id === target), after);
    return;
  }
  const anchor = tab.items.find(product => product.id === target);
  const source = tab.items.find(product => product.id === item);
  if (!source || !anchor) return;
  if (buy) {
    moveRelative(tab.queue, item, target, after);
    return;
  }
  const queued = new Set(tab.queue);
  const visible = tab.items.filter(product => !queued.has(product.id));
  moveRelative(visible, source, anchor, after);
  let index = 0;
  tab.items = tab.items.map(product => queued.has(product.id) ? product : visible[index++]);
}
