import { must } from './misc'

/**
 * Sends a PATCH request that Rails answers with a Turbo Stream,
 * authenticated with the page's CSRF token.
 */
export async function patchTurboStream(url: string): Promise<Response> {
  const token = must(document.querySelector<HTMLMetaElement>('meta[name=csrf-token]')).content
  return fetch(url, {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'text/vnd.turbo-stream.html',
      'X-CSRF-Token': token,
    },
  })
}

/**
 * Appends a `<script>` to the body unless one with the same `src` is already there.
 * Resolves when the script has loaded.
 */
export function loadScript(src: string, attrs: Record<string, string> = {}): Promise<void> {
  return new Promise((resolve, reject) => {
    const existing = document.querySelector(`script[src="${src}"]`)
    if (existing) return resolve()

    const script = document.createElement('script')
    script.src = src

    Object.keys(attrs).forEach(key => {
      script.setAttribute(key, attrs[key])
    })

    script.onload = () => resolve()
    script.onerror = () => reject()

    document.body.appendChild(script)
  })
}
