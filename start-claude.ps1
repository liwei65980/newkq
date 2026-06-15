Set-ExecutionPolicy Bypass -Scope Process -Force
$env:ANTHROPIC_BASE_URL = "https://api.deepseek.com/anthropic"
$env:ANTHROPIC_AUTH_TOKEN = "sk-d84d43c5e87e4401a6963131abd559d7"
$env:ANTHROPIC_MODEL = "deepseek-v4-pro"

$env:ANTHROPIC_DEFAULT_HAIKU_MODEL="deepseek-v4-flash"
$env:CLAUDE_CODE_SUBAGENT_MODEL="deepseek-v4-flash"
claude