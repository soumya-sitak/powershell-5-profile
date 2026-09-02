# ---------------------------------------------------------------------------
#  profile.secrets.example.ps1  --  TEMPLATE (safe to commit)
# ---------------------------------------------------------------------------
#  Copy to profile.secrets.ps1 and fill in your values:
#
#      Copy-Item profile.secrets.example.ps1 profile.secrets.ps1
#
#  profile.secrets.ps1 is git-ignored and loaded by profile.d\80-integrations.ps1.
#  Keep every API key, token and connection string in the local copy only.
# ---------------------------------------------------------------------------

# $env:CURSOR_API_KEY = 'your-key-here'

$env:ANTHROPIC_BASE_URL   = 'https://openrouter.ai/api'
$env:ANTHROPIC_AUTH_TOKEN = ''
$env:OPENROUTER_API_KEY   = ''
$env:ANTHROPIC_MODEL      = 'minimax/minimax-m3:free'
$env:CLAUDE_CODE_DISABLE_UNKNOWN_MODEL_WINDOW_ENFORCEMENT = '1'
