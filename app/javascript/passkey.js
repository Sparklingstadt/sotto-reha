import { browserSupportsWebAuthn, startAuthentication, startRegistration } from "@simplewebauthn/browser"

const messages = {
  cancelled: "パスキーの操作がキャンセルされました",
  duplicate: "この端末にはすでにパスキーが設定されています",
  failed: "パスキーを利用できませんでした。もう一度お試しください",
}

async function post(url, body = {}) {
  const response = await fetch(url, {
    method: "POST",
    headers: {
      "Accept": "application/json",
      "Content-Type": "application/json",
      "X-CSRF-Token": document.querySelector("meta[name=csrf-token]")?.content ?? "",
    },
    body: JSON.stringify(body),
  })
  if (!response.ok) throw new Error(`HTTP ${response.status}`)
  return response
}

export const supportsPasskey = browserSupportsWebAuthn

// Offered only on smartphones: a touch screen plus a built-in screen lock such
// as face or fingerprint recognition.
export async function canSetUpPasskeyOnThisDevice() {
  if (!supportsPasskey() || !matchMedia("(pointer: coarse)").matches) return false
  try {
    return await PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable()
  } catch {
    return false
  }
}

export async function registerPasskey(optionsUrl, url) {
  const optionsJSON = await (await post(optionsUrl)).json()
  await post(url, { credential: await startRegistration({ optionsJSON }) })
}

export async function signInWithPasskey(optionsUrl, url) {
  const optionsJSON = await (await post(optionsUrl)).json()
  return (await (await post(url, { credential: await startAuthentication({ optionsJSON }) })).json()).url
}

export function passkeyErrorMessage(error) {
  if (error.name === "NotAllowedError" || error.name === "AbortError") return messages.cancelled
  if (error.name === "InvalidStateError") return messages.duplicate
  return messages.failed
}
