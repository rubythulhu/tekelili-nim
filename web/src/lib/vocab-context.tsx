/**
 * Vocabulary Context - Provides dynamic vocabulary for theme-based text
 */

import React, { createContext, useContext, useEffect, useState } from 'react'
import { getThemedLogoUrl } from './theme-startup'

export interface VocabularyData {
  tabs: Record<string, string>
  entities: Record<string, string>
  agentStatus: Record<string, string>
  actions: Record<string, string>
  descriptions: Record<string, string>
}

interface VocabContextValue {
  vocab: VocabularyData | null
  loading: boolean
  error: string | null
  currentVocabTheme: string
  currentColorTheme: string
  logoUrl: string
  loadVocab: (themeId: string) => Promise<void>
  updateColorTheme: (themeId: string) => void
}

const VocabContext = createContext<VocabContextValue | undefined>(undefined)

export function useVocab() {
  const context = useContext(VocabContext)
  if (context === undefined) {
    throw new Error('useVocab must be used within a VocabProvider')
  }
  return context
}

/**
 * Helper hook for easy vocabulary lookup
 */
export function useVocabText() {
  const { vocab } = useVocab()
  
  return {
    // Tab names
    dashboard: vocab?.tabs.dashboard || 'Dashboard',
    agents: vocab?.tabs.agents || 'Agents', 
    knowledge: vocab?.tabs.knowledge || 'Knowledge',
    settings: vocab?.tabs.settings || 'Settings',
    shifts: vocab?.tabs.shifts || 'Sessions',
    mcpTools: vocab?.tabs.mcpTools || 'MCP Tools',
    
    // Entities
    agent: vocab?.entities.agent || 'agent',
    agentsPlural: vocab?.entities.agents || 'agents',
    user: vocab?.entities.user || 'user',
    users: vocab?.entities.users || 'users',
    
    // Agent status
    hired: vocab?.agentStatus?.hired || 'hired',
    fired: vocab?.agentStatus?.fired || 'fired',
    retired: vocab?.agentStatus?.retired || 'retired',
    candidate: vocab?.agentStatus?.candidate || 'candidate',
    
    // Actions
    addKnowledge: vocab?.actions?.addKnowledge || 'Add Knowledge',
    runTool: vocab?.actions?.runTool || 'Run Tool',
    executeTool: vocab?.actions?.executeTool || 'Execute Tool',
    callTool: vocab?.actions?.callTool || 'Call Tool',
  }
}

interface VocabProviderProps {
  children: React.ReactNode
  initialTheme?: string
  initialColorTheme?: string
}

export function VocabProvider({ children, initialTheme = 'tekelili', initialColorTheme = 'tekelili' }: VocabProviderProps) {
  const [vocab, setVocab] = useState<VocabularyData | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [currentVocabTheme, setCurrentVocabTheme] = useState(initialTheme)
  const [currentColorTheme, setCurrentColorTheme] = useState(initialColorTheme)
  const [logoUrl, setLogoUrl] = useState(getThemedLogoUrl(initialColorTheme))

  const loadVocab = async (themeId: string) => {
    setLoading(true)
    setError(null)
    
    try {
      const response = await fetch(`/api/vocab/${themeId}.json`)
      if (!response.ok) {
        throw new Error(`Failed to load vocabulary for theme: ${themeId}`)
      }
      
      const vocabData = await response.json()
      setVocab(vocabData)
      setCurrentVocabTheme(themeId)
    } catch (err) {
      console.error('Error loading vocabulary:', err)
      setError(err instanceof Error ? err.message : 'Unknown error')
    } finally {
      setLoading(false)
    }
  }

  const updateColorTheme = (themeId: string) => {
    setCurrentColorTheme(themeId)
    setLogoUrl(getThemedLogoUrl(themeId))
  }

  useEffect(() => {
    loadVocab(initialTheme)
  }, [initialTheme])

  return (
    <VocabContext.Provider value={{
      vocab,
      loading,
      error,
      currentVocabTheme,
      currentColorTheme,
      logoUrl,
      loadVocab,
      updateColorTheme
    }}>
      {children}
    </VocabContext.Provider>
  )
}