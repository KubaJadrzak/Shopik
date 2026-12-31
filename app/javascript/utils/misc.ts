export function must<T>(value: T): NonNullable<T> {
  if (value === undefined || value === null) {
    throw new Error('value must be defined')
  }

  return value
}
