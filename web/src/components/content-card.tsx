import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { LucideIcon } from 'lucide-react'

interface ContentCardProps {
  title: string
  description?: string
  icon?: LucideIcon
  colorVariant?: 'primary' | 'secondary' | 'accent'
  className?: string
  children: React.ReactNode
}

export function ContentCard({
  title,
  description,
  icon: Icon,
  colorVariant = 'primary',
  className = '',
  children
}: ContentCardProps) {
  const colorClasses = {
    primary: {
      icon: 'text-primary',
      description: 'text-secondary'
    },
    secondary: {
      icon: 'text-secondary',
      description: 'text-primary'
    },
    accent: {
      icon: 'text-accent',
      description: 'text-primary'
    }
  }

  const colors = colorClasses[colorVariant]

  return (
    <Card className={`bg-card/20 ${className}`}>
      <CardHeader className={Icon ? "flex flex-row items-center justify-between space-y-0 pb-2" : ""}>
        <div>
          <CardTitle className="text-sm font-medium text-foreground">{title}</CardTitle>
          {description && (
            <CardDescription className={`text-xs ${colors.description}`}>
              {description}
            </CardDescription>
          )}
        </div>
        {Icon && (
          <Icon className={`h-4 w-4 ${colors.icon}`} />
        )}
      </CardHeader>
      <CardContent>
        {children}
      </CardContent>
    </Card>
  )
}
