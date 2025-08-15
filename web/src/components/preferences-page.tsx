import { useState, useEffect } from 'react'
import { DashboardLayout } from '@/components/dashboard-layout'
import { ContentCard } from '@/components/content-card'
import { Button } from '@/components/ui/button'
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select'
import { Badge } from '@/components/ui/badge'
import { Palette, Type, Info, Settings } from 'lucide-react'
import { updateTheme as liveUpdateTheme } from '@/lib/live-theme-switcher'
import { useVocab, useVocabText } from '@/lib/vocab-context'

interface Theme {
  id: string
  name: string
  description?: string
}

interface SystemInfo {
  version: string
  platform: string
  nodeVersion: string
}

interface PreferencesData {
  colorThemes: Theme[]
  vocabOptions: Theme[]
  currentColorTheme: string
  currentVocabTheme: string
  currentColorThemeName: string
  currentVocabThemeName: string
  systemInfo: SystemInfo
}

export function PreferencesPage() {
  const [preferences, setPreferences] = useState<PreferencesData | null>(null)
  const [loading, setLoading] = useState(true)
  const [saving, setSaving] = useState(false)
  const { loadVocab, updateColorTheme } = useVocab()
  const vocab = useVocabText()

  // Load preferences data
  useEffect(() => {
    loadPreferences()
  }, [])

  const loadPreferences = async () => {
    try {
      const response = await fetch('/api/v1/preferences')
      if (response.ok) {
        const data = await response.json()
        setPreferences(data)
      }
    } catch (error) {
      console.error('Error loading preferences:', error)
    } finally {
      setLoading(false)
    }
  }

  const updateTheme = async (type: 'web' | 'vocab', value: string) => {
    if (!preferences) return

    setSaving(true)
    try {
      const response = await fetch('/api/v1/preferences/theme', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          [type]: value,
          changeType: type === 'web' ? 'color' : 'vocab'
        }),
      })

      if (response.ok) {
        // Calculate new theme values
        const newColorTheme = type === 'web' ? value : preferences.currentColorTheme
        const newVocabTheme = type === 'vocab' ? value : preferences.currentVocabTheme
        
        // Update local state
        setPreferences(prev => {
          if (!prev) return prev
          const updated = { ...prev }
          if (type === 'web') {
            updated.currentColorTheme = value
            updated.currentColorThemeName = prev.colorThemes.find(t => t.id === value)?.name || value
          } else {
            updated.currentVocabTheme = value
            updated.currentVocabThemeName = prev.vocabOptions.find(t => t.id === value)?.name || value
          }
          return updated
        })

        // Apply theme changes without page reload using the actual new values
        const themeResult = await liveUpdateTheme(newColorTheme, newVocabTheme)
        if (!themeResult.success) {
          console.error('Live theme update failed:', themeResult.error)
          // Fallback to page reload if live update fails
          window.location.reload()
        }
        
        // If vocab theme changed, reload vocabulary
        if (type === 'vocab') {
          await loadVocab(newVocabTheme)
        }
        
        // If color theme changed, update logo
        if (type === 'web') {
          updateColorTheme(newColorTheme)
        }
      }
    } catch (error) {
      console.error('Error updating theme:', error)
    } finally {
      setSaving(false)
    }
  }

  if (loading) {
    return (
      <DashboardLayout title={vocab.settings} subtitle="Loading preferences...">
        <div className="flex items-center justify-center p-8">
          <div className="animate-pulse text-muted-foreground">Loading...</div>
        </div>
      </DashboardLayout>
    )
  }

  if (!preferences) {
    return (
      <DashboardLayout title={vocab.settings} subtitle="Error loading preferences">
        <ContentCard title="Error" icon={Info} colorVariant="accent">
          <p className="text-sm">Could not load preferences. Please try refreshing the page.</p>
        </ContentCard>
      </DashboardLayout>
    )
  }

  return (
    <DashboardLayout 
      title={vocab.settings} 
      subtitle="Configure your cosmic interface preferences"
      statusBadge={{ 
        text: saving ? "Saving..." : "Ready", 
        variant: saving ? "secondary" : "outline" 
      }}
    >
      <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-3">
        {/* Color Theme Selection */}
        <ContentCard
          title="Color Theme"
          description={`Current: ${preferences.currentColorThemeName}`}
          icon={Palette}
          colorVariant="primary"
        >
          <div className="space-y-3">
            <Select
              value={preferences.currentColorTheme}
              onValueChange={(value) => updateTheme('web', value)}
              disabled={saving}
            >
              <SelectTrigger className="w-full bg-primary/10 border-primary/30">
                <SelectValue placeholder="Select color theme" />
              </SelectTrigger>
              <SelectContent>
                {preferences.colorThemes.map((theme) => (
                  <SelectItem key={theme.id} value={theme.id}>
                    {theme.name}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
            <Badge variant="secondary" className="text-xs">
              Live preview enabled
            </Badge>
          </div>
        </ContentCard>

        {/* Vocabulary Theme Selection */}
        <ContentCard
          title="Vocabulary Theme"
          description={`Current: ${preferences.currentVocabThemeName}`}
          icon={Type}
          colorVariant="secondary"
        >
          <div className="space-y-3">
            <Select
              value={preferences.currentVocabTheme}
              onValueChange={(value) => updateTheme('vocab', value)}
              disabled={saving}
            >
              <SelectTrigger className="w-full bg-secondary/10 border-secondary/30">
                <SelectValue placeholder="Select vocabulary theme" />
              </SelectTrigger>
              <SelectContent>
                {preferences.vocabOptions.map((theme) => (
                  <SelectItem key={theme.id} value={theme.id}>
                    {theme.name}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
            <Badge variant="primary" className="text-xs">
              Live vocabulary switching
            </Badge>
          </div>
        </ContentCard>

        {/* System Information */}
        <ContentCard
          title="System Info"
          description={`${preferences.systemInfo.platform} • ${preferences.systemInfo.nodeVersion}`}
          icon={Info}
          colorVariant="accent"
        >
          <div className="space-y-2">
            <div className="text-lg font-bold text-accent">
              v{preferences.systemInfo.version}
            </div>
            <div className="text-xs text-muted-foreground">
              Tekelili Agent Platform
            </div>
          </div>
        </ContentCard>
      </div>
    </DashboardLayout>
  )
}