/**
 * Theme Integration with Tekelili's existing theme system
 * 
 * This module bridges the server-generated theme CSS variables
 * with our React/shadcn components
 */

export interface TekeliliTheme {
  id: string
  name: string
  colors: {
    primary: string
    secondary: string
    accent: string
    secondaryAccent: string
    background: string
    foreground: string
  }
  fonts?: {
    logotype?: string
    headings?: string
    bodytext?: string
    monospace?: string
  }
}

/**
 * Load available themes from the server
 */
export async function loadThemes(): Promise<TekeliliTheme[]> {
  try {
    const response = await fetch('/api/themes')
    if (response.ok) {
      return await response.json()
    }
  } catch (error) {
    console.warn('Failed to load themes:', error)
  }
  return []
}

/**
 * Apply a theme by setting the data-theme attribute and body class
 */
export function applyTheme(themeId: string) {
  const root = document.documentElement
  const body = document.body
  
  if (root) {
    // Set data-theme attribute for CSS variables
    root.setAttribute('data-theme', themeId)
    localStorage.setItem('preferred-theme', themeId)
    
    // Add theme body class for additional overrides (like fonts, glow effects)
    if (body) {
      // Remove any existing theme classes first
      body.className = body.className.replace(/theme-\w+/g, '')
      body.classList.add(`theme-${themeId}`)
    }
    
    // Dispatch theme change event
    const event = new CustomEvent('theme-changed', {
      detail: { themeId }
    })
    document.dispatchEvent(event)
  }
}

/**
 * Get the currently active theme ID
 */
export function getCurrentTheme(): string {
  return document.documentElement.getAttribute('data-theme') || 'tekelili'
}

/**
 * Get the user's preferred theme from localStorage
 */
export function getPreferredTheme(): string {
  return localStorage.getItem('preferred-theme') || 'tekelili'
}

/**
 * Initialize theme on app startup
 */
export function initializeTheme() {
  const preferredTheme = getPreferredTheme()
  applyTheme(preferredTheme)
}

/**
 * Force dark mode by ensuring we always use dark theme variants
 */
export function ensureDarkMode() {
  document.documentElement.classList.add('dark')
}