import { StatCard } from '@/components/stat-card'
import { ContentCard } from '@/components/content-card'
import { DashboardLayout } from '@/components/dashboard-layout' 
import { Code, Database, Globe, GitBranch } from 'lucide-react'

// Example of how plugins could create their own dashboard widgets
export function ExamplePluginDashboard() {
  return (
    <DashboardLayout 
      title="Development Tools"
      statusBadge={{ text: "All Systems Go", variant: "secondary" }}
    >
      {/* Stats using StatCard (inherits from ContentCard) */}
      <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-3">
        <StatCard
          title="Code Lines"
          value="12,345"
          description="Lines written today"
          icon={Code}
          colorVariant="primary"
        />
        
        <StatCard
          title="DB Queries"
          value={567}
          description="Optimized this week"
          icon={Database}
          colorVariant="secondary"
        />
        
        <StatCard
          title="API Calls"
          value="2.1K"
          description="External services"
          icon={Globe}
          colorVariant="accent"
        />
      </div>

      {/* Larger cards using ContentCard directly */}
      <div className="grid gap-4 md:grid-cols-2">
        <ContentCard
          title="Recent Commits"
          description="Git activity from your team"
          icon={GitBranch}
          colorVariant="primary"
        >
          <div className="space-y-3">
            <div className="flex justify-between">
              <span className="text-sm">feat: add React dashboard</span>
              <span className="text-xs text-muted-foreground">2h ago</span>
            </div>
            <div className="flex justify-between">
              <span className="text-sm">fix: theme color inheritance</span>
              <span className="text-xs text-muted-foreground">4h ago</span>
            </div>
          </div>
        </ContentCard>

        <ContentCard
          title="Custom Plugin Data"
          description="Whatever content your plugin needs"
          icon={Database}
          colorVariant="secondary"
        >
          <p className="text-sm">Plugin content can be anything - charts, lists, forms, etc.</p>
        </ContentCard>
      </div>
    </DashboardLayout>
  )
}

// Plugins could also export individual widgets for mixing with other content
export const CustomGitStatsWidget = () => (
  <StatCard
    title="Git Commits"
    value={42}
    description="This sprint"
    icon={Code}
    colorVariant="primary"
  />
)