import React from 'react'
import ReactDOM from 'react-dom/client'
import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { ReactQueryDevtools } from '@tanstack/react-query-devtools'
import { RouterProvider, createRouter } from '@tanstack/react-router'

// Import the generated route tree
import { routeTree } from './routeTree.gen'
import './styles/globals.css'
import { initializeThemeOnStartup, loadUserThemePreferences } from './lib/theme-startup'
import { VocabProvider } from './lib/vocab-context'

// Initialize correct theme from user preferences
initializeThemeOnStartup().catch(console.error)

// Create a new query client instance
const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 1000 * 60 * 5, // 5 minutes
    },
  },
})

// Create a new router instance
const router = createRouter({ routeTree })

// Register the router instance for type safety
declare module '@tanstack/react-router' {
  interface Register {
    router: typeof router
  }
}

// App component with vocabulary support
function App() {
  const [themesLoaded, setThemesLoaded] = React.useState(false)
  const [vocabTheme, setVocabTheme] = React.useState('tekelili')
  const [colorTheme, setColorTheme] = React.useState('tekelili')
  
  React.useEffect(() => {
    // Load user theme preferences
    loadUserThemePreferences().then(preferences => {
      setVocabTheme(preferences.currentVocabTheme)
      setColorTheme(preferences.currentColorTheme)
      setThemesLoaded(true)
    })
  }, [])
  
  // Don't render until themes are loaded to avoid logo flashing
  if (!themesLoaded) {
    return <div className="flex items-center justify-center min-h-screen">Loading...</div>
  }
  
  return (
    <VocabProvider initialTheme={vocabTheme} initialColorTheme={colorTheme}>
      <RouterProvider router={router} />
      <ReactQueryDevtools initialIsOpen={false} />
    </VocabProvider>
  )
}

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <QueryClientProvider client={queryClient}>
      <App />
    </QueryClientProvider>
  </React.StrictMode>,
)