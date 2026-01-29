/**
 * User utility functions for handling localStorage and UUID validation
 */

import { validateUserID } from './uuidUtils';
import { supabase } from './supabaseClient';

/**
 * Get user from localStorage and validate UUID
 * If user has invalid ID (integer), fetch from database using email
 */
export const getUserFromStorage = async (): Promise<any | null> => {
  try {
    const userData = localStorage.getItem("user");
    if (!userData) {
      return null;
    }

    const parsedUser = JSON.parse(userData);
    
    // Validate user ID is UUID
    const userValidation = validateUserID(parsedUser?.id);
    if (!userValidation.valid) {
      console.warn('Invalid user ID in localStorage, fetching from database...', parsedUser.id);
      
      // If user has email, fetch from database to get UUID
      if (parsedUser?.email) {
        const { data: dbUser, error } = await supabase
          .from('users')
          .select('*')
          .eq('email', parsedUser.email)
          .single();
        
        if (error || !dbUser) {
          console.error('Failed to fetch user from database:', error);
          // Clear invalid user data
          localStorage.removeItem("user");
          return null;
        }
        
        // Update localStorage with UUID
        localStorage.setItem("user", JSON.stringify(dbUser));
        return dbUser;
      } else {
        // No email, clear invalid data
        localStorage.removeItem("user");
        return null;
      }
    }
    
    return parsedUser;
  } catch (error) {
    console.error('Error loading user from storage:', error);
    localStorage.removeItem("user");
    return null;
  }
};

/**
 * Validate user ID before using it in database operations
 * Shows error toast if invalid
 */
export const validateUserBeforeOperation = (userId: any): { valid: boolean; error?: string } => {
  const validation = validateUserID(userId);
  if (!validation.valid) {
    console.error('Invalid user ID:', userId);
    // Clear invalid user data
    localStorage.removeItem("user");
  }
  return validation;
};
