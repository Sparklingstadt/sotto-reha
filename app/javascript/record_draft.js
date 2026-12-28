// Unsaved record for one day, kept while the user picks menus on another page.
export function readDraft(key) {
  try {
    const draft = JSON.parse(sessionStorage.getItem(key))
    return draft && typeof draft === "object" ? draft : null
  } catch {
    sessionStorage.removeItem(key)
    return null
  }
}

export function writeDraft(key, draft) {
  sessionStorage.setItem(key, JSON.stringify(draft))
}

export function clearDraft(key) {
  sessionStorage.removeItem(key)
}
