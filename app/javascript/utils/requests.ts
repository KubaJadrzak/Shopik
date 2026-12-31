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
