// throws an error when the value is null or undefined
// otherwise returns the value
export function must<T>(value: T): NonNullable<T> {
  if (value === undefined || value === null) {
    throw new Error('value must be defined')
  }

  return value
}
