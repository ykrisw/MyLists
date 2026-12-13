"use strict";

const databases = ["mylists.offline", "mylists_test.offline"];
const preferencePrefixes = ["mylists.preferences.", "mylists_test.preferences."];
const form = document.querySelector("form");
const button = form.querySelector("button");
const confirmation = form.querySelector("input");
const status = document.querySelector("#status");

function deleteDatabase(name) {
  return new Promise((resolve, reject) => {
    const request = indexedDB.deleteDatabase(name);
    request.onsuccess = () => resolve();
    request.onerror = () => reject(request.error);
    request.onblocked = () => {
      status.textContent =
        "Waiting for other MyLists tabs to close. / Zamknij pozostałe karty MyLists.";
    };
  });
}

form.addEventListener("submit", async event => {
  event.preventDefault();
  if (!confirmation.checked || button.disabled) return;
  button.disabled = true;
  status.textContent = "Clearing MyLists data… / Usuwanie danych MyLists…";
  try {
    await Promise.all(databases.map(deleteDatabase));
    for (const key of Object.keys(localStorage)) {
      if (preferencePrefixes.some(prefix => key.startsWith(prefix))) {
        localStorage.removeItem(key);
      }
    }
    status.textContent = "MyLists browser data cleared. / Usunięto dane przeglądarki MyLists.";
  } catch {
    status.textContent = "Could not clear all MyLists data. / Nie udało się usunąć wszystkich danych MyLists.";
    button.disabled = false;
  }
});
