export function showToast(message) {
  document.querySelectorAll(".toast").forEach((toast) => toast.remove())
  const template = document.getElementById("toast-template")
  if (!template) return
  const toast = template.content.firstElementChild.cloneNode(true)
  toast.querySelector("span").textContent = message
  document.body.append(toast)
}
