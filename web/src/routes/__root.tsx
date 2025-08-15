import { createRootRoute, Outlet } from '@tanstack/react-router'
import { SidebarProvider } from '@/components/ui/sidebar'
import { AppSidebar } from '@/components/app-sidebar'
import { AppHeader } from '@/components/app-header'

export const Route = createRootRoute({
  component: () => (
    <div className="h-screen">
      <AppHeader />
      <div className="flex h-screen">
        <SidebarProvider>
          <div className="fixed left-0 bottom-0 z-40 w-64" style={{ top: '4rem' }}>
            <AppSidebar />
          </div>
          <main className="flex-1 overflow-y-auto" style={{ marginLeft: '16rem', paddingTop: '4rem' }}>
            <Outlet />
          </main>
        </SidebarProvider>
      </div>
    </div>
  ),
})