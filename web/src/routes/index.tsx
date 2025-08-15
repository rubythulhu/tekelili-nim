import { createFileRoute } from '@tanstack/react-router'
import { TekeliliDashboard } from '@/components/tekelili-dashboard'

export const Route = createFileRoute('/')({
  component: Dashboard,
})

function Dashboard() {
  return <TekeliliDashboard />
}