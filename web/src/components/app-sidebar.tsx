import * as React from "react"
import {
  BarChart3,
  Users,
  Brain,
  Activity,
  Zap,
  Settings,
  HelpCircle,
  Search,
} from "lucide-react"

import { NavMain } from "@/components/nav-main"
import { NavSecondary } from "@/components/nav-secondary"
import { NavUser } from "@/components/nav-user"
import { useVocabText, useVocab } from "@/lib/vocab-context"
import {
  Sidebar,
  SidebarContent,
  SidebarFooter,
  SidebarHeader,
  SidebarMenu,
  SidebarMenuButton,
  SidebarMenuItem,
} from "@/components/ui/sidebar"

export function AppSidebar({ ...props }: React.ComponentProps<typeof Sidebar>) {
  const vocab = useVocabText()
  const { logoUrl } = useVocab()
  
  const data = {
    user: {
      name: "Ruby",
      email: "ruby@tekelili.dev",
      avatar: logoUrl,
    },
    navMain: [
      {
        title: vocab.dashboard,
        url: "/",
        icon: BarChart3,
      },
      {
        title: vocab.agents, 
        url: "/agents",
        icon: Users,
      },
      {
        title: vocab.knowledge,
        url: "/knowledge", 
        icon: Brain,
      },
      {
        title: vocab.shifts,
        url: "/shifts",
        icon: Activity,
      },
      {
        title: vocab.mcpTools,
        url: "/mcp-tools",
        icon: Zap,
      },
    ],
    navSecondary: [
      {
        title: vocab.settings,
        url: "/settings",
        icon: Settings,
      },
      {
        title: "Help",
        url: "/help",
        icon: HelpCircle,
      },
      {
        title: "Search",
        url: "/search",
        icon: Search,
      },
    ],
  }

  return (
    <Sidebar collapsible="offcanvas" {...props}>
      <SidebarContent className="py-4" style={{ paddingTop: '4rem' }}>
        <NavMain items={data.navMain} />
        <NavSecondary items={data.navSecondary} className="mt-auto" />
      </SidebarContent>
      <SidebarFooter>
        <NavUser user={data.user} />
      </SidebarFooter>
    </Sidebar>
  )
}
