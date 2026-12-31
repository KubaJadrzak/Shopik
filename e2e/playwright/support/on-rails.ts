import { request, expect } from '@playwright/test'
import { serverURL } from './servers'

const contextPromise = request.newContext({ baseURL: serverURL(Number(process.env.TEST_PARALLEL_INDEX ?? 0)) })

export async function app(name: string, options: unknown = {}) {
  const context = await contextPromise
  const response = await context.post('/__e2e__/command', { data: { name, options } })
  await expect(response).toBeOK()
  const [result] = await response.json()
  return result
}

export async function appEval(code: string) {
  return app('eval', code)
}

export async function appFactories(factories: unknown[][]) {
  return app('factory_bot', factories)
}
