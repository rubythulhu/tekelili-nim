import { Badge } from '@/components/ui/badge'
import { Activity } from 'lucide-react'

interface DashboardLayoutProps {
  title: string
  subtitle?: string
  statusBadge?: {
    text: string
    variant?: 'default' | 'secondary' | 'destructive' | 'outline'
  }
  children: React.ReactNode
}

export function DashboardLayout({ 
  title, 
  subtitle, 
  statusBadge,
  children 
}: DashboardLayoutProps) {
  return (
    <div className="flex-1 space-y-4 p-4">
      {/* Page Header */}
      <div className="flex items-center justify-between">
        <div>
          <h1 
            className="text-3xl font-bold tracking-tight text-foreground" 
            style={{ fontFamily: 'var(--font-logotype, "Nixie One", serif)' }}
          >
            {title}
          </h1>
          {subtitle && (
            <p className="text-muted-foreground mt-1">{subtitle}</p>
          )}
        </div>
        {statusBadge && (
          <div className="flex items-center space-x-2">
            <Badge variant={statusBadge.variant || "outline"} className="border-secondary text-secondary">
              <Activity className="mr-1 h-3 w-3" />
              {statusBadge.text}
            </Badge>
          </div>
        )}
      </div>

      {/* Content */}
      {children}
    </div>
  )
}