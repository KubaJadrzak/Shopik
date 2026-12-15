export const workers = Number(process.env.E2E_WORKERS ?? 4)

export function serverPort(index: number) {
  return 3001 + index
}

export function serverURL(index: number) {
  return `http://localhost:${serverPort(index)}`
}
