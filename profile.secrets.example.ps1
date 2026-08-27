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

$env:MY_API_KEY = 'your-key-here'
# $env:CURSOR_API_KEY = 'your-key-here'
