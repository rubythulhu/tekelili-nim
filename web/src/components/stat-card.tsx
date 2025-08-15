import { ContentCard } from '@/components/content-card'
import { LucideIcon } from 'lucide-react'

interface StatCardProps {
  title: string
  value: string | number
  description?: string
  icon: LucideIcon
  colorVariant?: 'primary' | 'secondary' | 'accent'
}

export function StatCard({ 
  title, 
  value, 
  description, 
  icon, 
  colorVariant = 'primary' 
}: StatCardProps) {
  const colorClasses = {
    primary: {
      value: 'text-primary'
    },
    secondary: {
      value: 'text-secondary'
    },
    accent: {
      value: 'text-accent'
    }
  }

  const colors = colorClasses[colorVariant]

  return (
    <ContentCard
      title={title}
      description={description}
      icon={icon}
      colorVariant={colorVariant}
    >
      <div className={`text-2xl font-bold ${colors.value}`}>{value}</div>
    </ContentCard>
  )
}