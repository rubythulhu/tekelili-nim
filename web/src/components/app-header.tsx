import * as React from "react"
import { Badge } from "@/components/ui/badge"
import { Button } from "@/components/ui/button"
import { Activity, Settings, User } from "lucide-react"
import { useVocab } from "@/lib/vocab-context"

export function AppHeader() {
  const { logoUrl } = useVocab()

  return (
    <header className="fixed top-0 left-0 right-0 z-50 h-16 border-b border-border/40 bg-background/95 backdrop-blur supports-[backdrop-filter]:bg-background/60">
      <div className="flex h-16 items-center justify-between px-4">
        {/* Left side - Logo and Brand */}
        <div className="flex items-center gap-3">
          <img 
            src={logoUrl} 
            alt="Tekelili" 
            className="h-10 w-10 flex-shrink-0"
          />
          <span 
            className="font-bold text-primary logotype"
            style={{ fontFamily: 'var(--font-logotype, "Nixie One", serif)' }}
          >
            Tekelili
          </span>
        </div>

        {/* Right side - Quick stats and actions */}
        <div className="flex items-center gap-4">
          {/* Quick Stats */}
          <div className="hidden md:flex items-center gap-3">
            <Badge variant="outline" className="border-secondary/30 text-secondary">
              24 Agents
            </Badge>
            <Badge variant="outline" className="border-accent/30 text-accent">
              89 Knowledge
            </Badge>
            <Badge variant="outline" className="border-primary/30 text-primary">
              <Activity className="mr-1 h-3 w-3" />
              System Ready
            </Badge>
          </div>

          {/* Action Buttons */}
          <div className="flex items-center gap-2">
            <Button variant="ghost" size="icon" className="h-9 w-9">
              <Settings className="h-4 w-4" />
            </Button>
            <Button variant="ghost" size="icon" className="h-9 w-9">
              <User className="h-4 w-4" />
            </Button>
          </div>
        </div>
      </div>
    </header>
  )
}