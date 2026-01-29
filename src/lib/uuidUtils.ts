/**
 * UUID validation and utility functions
 * Users table now uses UUIDs (best practice for Supabase)
 */

const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * Validates if a string is a valid UUID format
 */
export const isValidUUID = (id: string | null | undefined): boolean => {
  if (!id || typeof id !== 'string') {
    return false;
  }
  return UUID_REGEX.test(id);
};

/**
 * Validates user ID (must be UUID)
 * Returns error message if invalid
 */
export const validateUserID = (userId: string | number | null | undefined): { valid: boolean; error?: string } => {
  if (!userId) {
    return { valid: false, error: 'User ID is missing. Please log in again.' };
  }

  // Convert to string for validation
  const idString = String(userId);

  // Must be a valid UUID
  if (!isValidUUID(idString)) {
    return { 
      valid: false, 
      error: `User ID "${userId}" is not a valid UUID. Please log in again.` 
    };
  }

  return { valid: true };
};

/**
 * Converts user ID to string (UUID format)
 */
export const userIDToString = (userId: string | number | null | undefined): string => {
  if (!userId) {
    return '';
  }
  return String(userId);
};
