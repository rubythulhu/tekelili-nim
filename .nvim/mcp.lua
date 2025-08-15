-- TEKELILI MCP Configuration for Neovim
-- Reads .cursorrules directly to avoid duplication

local function read_cursorrules()
  -- Get the directory of this script
  local config_dir = debug.getinfo(1, "S").source:match("@(.*/)")
  if not config_dir then
    config_dir = vim.fn.expand("%:p:h")
  end

  -- Navigate up to project root and read .cursorrules
  local cursorrules_path = config_dir .. "../.cursorrules"
  local file = io.open(cursorrules_path, "r")

  if file then
    local content = file:read("*all")
    file:close()
    return content
  else
    -- Fallback if .cursorrules can't be read
    return "🎭 TEKELILI AGENT PLATFORM 🎭\n\nError: Could not read .cursorrules file from " .. cursorrules_path
  end
end

return {
  servers = {
    tekelili_dev = {
      command = "npm",
      args = { "run", "dev" },
      env = {},
      initial_prompt = read_cursorrules()
    }
  }
}
