#requires -Version 7

# TUI
if (-not (Get-Module Microsoft.PowerShell.ConsoleGuiTools)) {
    Install-Module Microsoft.PowerShell.ConsoleGuiTools -Scope CurrentUser -Force -ErrorAction SilentlyContinue
}
$module = (Get-Module Microsoft.PowerShell.ConsoleGuiTools -List).ModuleBase
Add-Type -Path (Join-Path $module 'Terminal.Gui.dll') -ErrorAction SilentlyContinue

# yaml support
if (-not (Get-Module powershell-yaml)) {
    Install-Module powershell-yaml -Scope CurrentUser -Force -ErrorAction SilentlyContinue
}
Import-Module powershell-yaml

# --- variables (all $script: so closures can see them) ---
$configPath = ".\config.yaml"
$script:config = @{}
$script:messages = @(@{ role = "system"; content = "you are a helpful assistant, made to answer any questions" })
$script:output = ""
$script:isProcessing = $false

# --- config loading ---
if (Test-Path -Path $configPath -PathType Leaf) {
    Write-Output "Reading config"
    $config = Get-Content -Path $configPath -Raw | ConvertFrom-Yaml
    $script:ip = $config.IP
    $script:key = $config.Key
    $script:model = $config.Model
}
else {
    $script:ip = Read-Host 'What is your API Domain/IP?'
    $script:key = Read-Host 'What is your Key?'
    $script:model = Read-Host 'What model do you want to use?'

    $config = @{
        IP = $script:ip
        Key = $script:key
        Model = $script:model
    }
    $config | ConvertTo-Yaml -OutFile $configPath -Force
}

# --- TUI setup ---
[Terminal.Gui.Application]::Init()
$window = [Terminal.Gui.Window]::new()
$window.Title = "PowershellGPT"

# Chat display — use a Label with a custom Text property instead
# because TextView.Text += doesn't work reliably in PS
$script:chatText = ""
$script:chatView = [Terminal.Gui.Label]::new()
$script:chatView.X = 0
$script:chatView.Y = 0
$script:chatView.Width = [Terminal.Gui.Dim]::Fill()
$script:chatView.Height = [Terminal.Gui.Dim]::Fill() - 3
$script:chatView.CanFocus = $false

# input
$inputField = [Terminal.Gui.TextField]::new()
$inputField.X = 0
$inputField.Y = [Terminal.Gui.Pos]::Bottom($window) - 3
$inputField.Width = [Terminal.Gui.Dim]::Fill() - 12
$inputField.Height = 1

# Button
$sendButton = [Terminal.Gui.Button]::new()
$sendButton.Text = "Send"
$sendButton.X = [Terminal.Gui.Pos]::Right($inputField) + 1
$sendButton.Y = [Terminal.Gui.Pos]::Bottom($window) - 3

# headers
$script:headers = @{
    "Content-Type" = "application/json"
    "Authorization" = "Bearer $script:key"
}

function Update-ChatView {
    $script:chatView.Text = [NStack.ustring]::Make([string]$script:chatText)
    $script:chatView.SetNeedsDisplay()
}

function Add-Chatline {
    param ([string]$Text)
    $script:chatText += "$Text`n"
    Update-ChatView
}

function AI {
    param ([string]$promptf)
    try {
        $script:messages += @{ role = "user"; content = $promptf }

        $body = @{
            model = $script:model
            messages = $script:messages
        } | ConvertTo-Json -Depth 10

        $responseObj = Invoke-RestMethod -Uri ($script:ip + "/v1/chat/completions") -Method Post -Headers $script:headers -Body $body

        $script:response = $responseObj.choices[0].message.content
        $script:messages += @{ role = "assistant"; content = $script:response }
        $script:output = "AI: $script:response"
    }
    catch {
        $script:output = "Error: $_"
    }
}

# --- Event handlers (use add_Clicked, not Add_Clicked) ---
$sendButton.add_Clicked({
    $prompt = $inputField.Text.ToString().Trim()
    if ([string]::IsNullOrWhiteSpace($prompt) -or $script:isProcessing) { return }

    $script:isProcessing = $true
    $sendButton.Text = "..."
    $inputField.Text = ""

    try {
        Add-Chatline "You: $prompt"
        AI $prompt
        Add-Chatline $script:output
    }
    finally {
        $script:isProcessing = $false
        $sendButton.Text = "Send"
    }
})

# Handle Enter key in the input field
$inputField.add_KeyDown({
    param($e)
    if ($e.KeyEvent.Key -eq [Terminal.Gui.Key]::Enter) {
        $sendButton.RaiseClicked()
    }
})

# Close on ESC
[Terminal.Gui.Application]::Top.add_KeyPress({
    param($e)
    if ($e.KeyEvent.Key -eq [Terminal.Gui.Key]::Esc) {
        [Terminal.Gui.Application]::RequestStop()
    }
})

$window.Add($chatView)
$window.Add($inputField)
$window.Add($sendButton)

[Terminal.Gui.Application]::Top.Add($window)
[Terminal.Gui.Application]::Run()
[Terminal.Gui.Application]::Shutdown()