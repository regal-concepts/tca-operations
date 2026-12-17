/**
 * Shared input validation helpers and schemas.
 * Add Zod (or similar) schemas here as features are implemented.
 */

export function requireNonEmptyString(value, fieldName) {
  if (typeof value !== "string" || value.trim().length === 0) {
    throw new Error(`${fieldName} is required.`);
  }
  return value.trim();
}
