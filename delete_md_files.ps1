# PowerShell script to delete all .md files except README.md
Get-ChildItem -Path ".\*.md" | Where-Object { $_.Name -ne "README.md" } | Remove-Item -Force
Write-Host "All markdown files except README.md have been deleted."