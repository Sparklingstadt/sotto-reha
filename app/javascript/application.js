import "@hotwired/turbo-rails"
import "controllers"
import { showToast } from "toast"

document.addEventListener("turbo:fetch-request-error", () => {
  showToast("通信できませんでした。接続を確認してもう一度お試しください")
})

// A frame got a page without that frame: the sign-in page after the session
// ended, or an error page. Keep what the user typed when it is an error.
document.addEventListener("turbo:frame-missing", (event) => {
  event.preventDefault()
  const { response, visit } = event.detail
  if (response.ok) visit(response.url)
  else showToast("保存できませんでした。もう一度お試しください")
})
