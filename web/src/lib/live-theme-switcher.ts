/**
 * Live theme switching utilities
 * Dynamically reload theme CSS and update body classes without page reload
 */

export interface ThemeUpdateResult {
  success: boolean
  error?: string
}

/**
 * Update the current theme by updating DOM attributes (CSS already contains all themes)
 */
export async function updateTheme(themeId: string, vocabId?: string): Promise<ThemeUpdateResult> {
  try {
    // Update HTML data-theme attribute
    document.documentElement.setAttribute('data-theme', themeId)
    
    // Update body class to match the new theme
    document.body.className = document.body.className.replace(/theme-\w+/g, '')
    document.body.classList.add(`theme-${themeId}`)
    
    // Update body data attributes for vocab
    document.body.setAttribute('data-theme', themeId)
    if (vocabId) {
      document.body.setAttribute('data-vocab', vocabId)
    }
    
    return { success: true }
    
  } catch (error) {
    console.error('Theme update failed:', error)
    return {
      success: false,
      error: error instanceof Error ? error.message : 'Unknown error'
    }
  }
}

/**
 * Get the current theme ID from the body class
 */
export function getCurrentThemeId(): string {
  const themeClass = Array.from(document.body.classList).find(cls => cls.startsWith('theme-'))
  return themeClass ? themeClass.replace('theme-', '') : 'tekelili'
}

/**
 * Preload a theme CSS file to reduce switching delay
 */
export function preloadTheme(themeId: string, vocabId?: string): void {
  const params = new URLSearchParams()
  params.set('theme', themeId)
  if (vocabId) {
    params.set('vocab', vocabId)
  }
  
  const themeCssUrl = `/themes.css?${params.toString()}`
  
  const link = document.createElement('link')
  link.rel = 'prefetch'
  link.href = themeCssUrl
  document.head.appendChild(link)
}