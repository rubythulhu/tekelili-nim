/**
 * Theme startup detection and correction
 * Fixes hardcoded theme attributes in index.html by fetching user preferences
 */

export interface ThemePreferences {
  currentColorTheme: string
  currentVocabTheme: string
}

/**
 * Load user preferences from the API
 */
export async function loadUserThemePreferences(): Promise<ThemePreferences> {
  try {
    const response = await fetch('/api/v1/preferences')
    if (response.ok) {
      const data = await response.json()
      return {
        currentColorTheme: data.currentColorTheme || 'tekelili',
        currentVocabTheme: data.currentVocabTheme || 'tekelili'
      }
    }
  } catch (error) {
    console.warn('Failed to load user preferences:', error)
  }
  
  return {
    currentColorTheme: 'tekelili',
    currentVocabTheme: 'tekelili'
  }
}

/**
 * Apply theme attributes to HTML elements
 */
export function applyThemeToDOM(colorTheme: string, vocabTheme: string): void {
  // Update HTML data-theme attribute
  document.documentElement.setAttribute('data-theme', colorTheme)
  
  // Update body class (remove old theme classes and add new one)
  document.body.className = document.body.className.replace(/theme-\w+/g, '')
  document.body.classList.add(`theme-${colorTheme}`)
  
  // Also set data attributes for vocab
  document.body.setAttribute('data-theme', colorTheme)
  document.body.setAttribute('data-vocab', vocabTheme)
}

/**
 * Get the themed logo URL for the current theme
 */
export function getThemedLogoUrl(colorTheme?: string): string {
  const theme = colorTheme || 'tekelili'
  return `/logo/${theme}.svg`
}

/**
 * Initialize correct theme on app startup
 */
export async function initializeThemeOnStartup(): Promise<void> {
  const preferences = await loadUserThemePreferences()
  applyThemeToDOM(preferences.currentColorTheme, preferences.currentVocabTheme)
}