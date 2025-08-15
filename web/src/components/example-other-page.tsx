import { DashboardLayout } from '@/components/dashboard-layout'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'

// Example of how to use DashboardLayout for other pages
export function ExampleOtherPage() {
  return (
    <DashboardLayout 
      title="Cultists" 
      subtitle="Agent management interface"
      statusBadge={{ text: "3 Active", variant: "secondary" }}
    >
      {/* Page-specific content goes here as children */}
      <Card className="bg-card/35">
        <CardHeader>
          <CardTitle>Agent List</CardTitle>
          <CardDescription>Manage your cosmic cultists</CardDescription>
        </CardHeader>
        <CardContent>
          <p>This would contain agent management content...</p>
        </CardContent>
      </Card>
    </DashboardLayout>
  )
}