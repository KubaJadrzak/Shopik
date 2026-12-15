import { test as base } from '@playwright/test'
import { serverURL } from './servers'

export const test = base.extend({
  baseURL: async ({}, use, testInfo) => {
    await use(serverURL(testInfo.parallelIndex))
  },
})

export { expect } from '@playwright/test'
