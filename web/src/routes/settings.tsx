import { createFileRoute } from '@tanstack/react-router'
import { PreferencesPage } from '@/components/preferences-page'

export const Route = createFileRoute('/settings')({
  component: Settings,
})

function Settings() {
  return <PreferencesPage />
}