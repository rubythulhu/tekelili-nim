import { Button } from '@/components/ui/button'
import { DashboardLayout } from '@/components/dashboard-layout'
import { StatCard } from '@/components/stat-card'
import { ContentCard } from '@/components/content-card'
import { Bot, Brain, BarChart3, Zap, Users, Activity } from 'lucide-react'
import { useVocabText } from '@/lib/vocab-context'

export function TekeliliDashboard() {
  const vocab = useVocabText()
  
  return (
    <DashboardLayout 
      title={vocab.dashboard}
      statusBadge={{ text: "System Active" }}
    >

      {/* Stats Cards */}
      <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-4">
        <StatCard
          title={`Active ${vocab.shifts}`}
          value={1}
          description="Stellara currently active"
          icon={Bot}
          colorVariant="primary"
        />
        
        <StatCard
          title="Tool Calls"
          value={4}
          description="+2 from last session"
          icon={Zap}
          colorVariant="secondary"
        />
        
        <StatCard
          title="Knowledge Items"
          value={89}
          description="Indexed and searchable"
          icon={Brain}
          colorVariant="accent"
        />
        
        <StatCard
          title={vocab.agents}
          value={24}
          description="Across 3 character packs"
          icon={Users}
          colorVariant="primary"
        />
      </div>

      {/* Main Content Grid */}
      <div className="grid gap-4 md:grid-cols-2 lg:grid-cols-7">
        {/* Recent Activity */}
        <ContentCard
          title="Recent Activity"
          description="Latest agent actions and tool usage"
          icon={Activity}
          colorVariant="secondary"
          className="col-span-4"
        >
          <div className="space-y-4">
            <div className="flex items-center space-x-4">
              <div className="flex h-9 w-9 items-center justify-center rounded-full bg-primary/20 cosmic-glow">
                <Bot className="h-4 w-4 text-primary" />
              </div>
              <div className="flex-1 space-y-1">
                <p className="text-sm font-medium text-foreground">Agent signed in</p>
                <p className="text-xs text-secondary">
                  Stellara started new shift • 2 minutes ago
                </p>
              </div>
            </div>
            <div className="flex items-center space-x-4">
              <div className="flex h-9 w-9 items-center justify-center rounded-full bg-secondary/20">
                <Zap className="h-4 w-4 text-secondary" />
              </div>
              <div className="flex-1 space-y-1">
                <p className="text-sm font-medium text-foreground">Tool call executed</p>
                <p className="text-xs text-primary">
                  agent_sign_in completed successfully • 2 minutes ago
                </p>
              </div>
            </div>
            <div className="flex items-center space-x-4">
              <div className="flex h-9 w-9 items-center justify-center rounded-full bg-accent/20 forbidden-glow">
                <Brain className="h-4 w-4 text-accent" />
              </div>
              <div className="flex-1 space-y-1">
                <p className="text-sm font-medium text-foreground">Knowledge updated</p>
                <p className="text-xs text-accent">
                  New project insights added • 5 minutes ago
                </p>
              </div>
            </div>
          </div>
        </ContentCard>

        {/* Quick Actions */}
        <ContentCard
          title="Quick Actions"
          description="Common tasks and shortcuts"
          icon={Zap}
          colorVariant="primary"
          className="col-span-3"
        >
          <div className="space-y-2">
            <Button className="w-full justify-start hover:bg-primary/20 text-primary hover:text-primary" variant="ghost">
              <Bot className="mr-2 h-4 w-4" />
              Sign in as {vocab.agent}
            </Button>
            <Button className="w-full justify-start hover:bg-secondary/20 text-secondary hover:text-secondary" variant="ghost">
              <BarChart3 className="mr-2 h-4 w-4" />
              View Analytics
            </Button>
            <Button className="w-full justify-start hover:bg-accent/20 text-accent hover:text-accent" variant="ghost">
              <Brain className="mr-2 h-4 w-4" />
              Search Knowledge
            </Button>
            <Button className="w-full justify-start hover:bg-primary/20 text-primary hover:text-primary" variant="ghost">
              <Users className="mr-2 h-4 w-4" />
              Browse {vocab.agents}
            </Button>
          </div>
        </ContentCard>
      </div>
    </DashboardLayout>
  )
}
