using namespace System.Net.Http
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$form = New-Object System.Windows.Forms.Form
$form.Size = New-Object System.Drawing.Size(600, 400)
$form.Text = "PowershellGPT"
$form.BackColor = "#1E1E1E"
$form.ForeColor = "white"

# Panel erstellen
$panel = New-Object System.Windows.Forms.TableLayoutPanel
$panel.Dock = [System.Windows.Forms.DockStyle]::Fill
$panel.ColumnCount = 2
$panel.RowCount = 2

# Spalten- und Zeilenstile
$panel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent, 90)))
$panel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Absolute, 50)))
$panel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent, 90)))
$panel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 30)))

# Steuerelemente hinzufügen (Control, ColumnIndex, RowIndex)
$Chat = New-Object System.Windows.Forms.RichTextBox
$Chat.Text = ""
$Chat.Dock = [System.Windows.Forms.DockStyle]::Fill
$Chat.ReadOnly = $true
$Chat.BackColor = "#1E1E1E"
$Chat.ForeColor = "white"
$panel.Controls.Add($Chat, 0, 0)

$txtBox = New-Object System.Windows.Forms.TextBox
$txtBox.Dock = [System.Windows.Forms.DockStyle]::Fill
$txtBox.BackColor = "#1E1E1E"
$txtBox.ForeColor = "white"
$panel.Controls.Add($txtBox, 0, 1)

$btn = New-Object System.Windows.Forms.Button
$btn.Text = "Send"
$btn.Dock = [System.Windows.Forms.DockStyle]::Fill
$panel.Controls.Add($btn, 1, 1)

$panel.SetColumnSpan($Chat, 2)

# --- variables ---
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

function Add-ChatLine {
    param([string]$Text)

    $Chat.AppendText("$Text`r`n")
    $Chat.SelectionStart = $Chat.TextLength
    $Chat.ScrollToCaret()
}

$script:client = [HttpClient]::new()
$Script:client.DefaultRequestHeaders.Authorization = [Headers.AuthenticationHeaderValue]::new("Bearer", $script:key)
$Script:client.DefaultRequestHeaders.Accept.Add([System.Net.Http.Headers.MediaTypeWithQualityHeaderValue]::new("application/json"))
<#>
# headers
$script:headers = @{
    "Content-Type" = "application/json"
    "Authorization" = "Bearer $script:key"
}
<#>

function updatemodelconfig {
    param ()
        $config = @{
            IP = $script:ip
            Key = $script:key
            Model = $script:model
        }
        $config | ConvertTo-Yaml -OutFile $configPath -Force
}

function AI {
    
    param ([string]$promptf)
    try {
        
    $script:messages += @{ role = "user"; content = $promptf }

    $body = @{
        model = $script:model
        messages = $script:messages
    } | ConvertTo-Json -Depth 10

    $uri = "http://" + $script:ip + "/v1/chat/completions"
    $content = [StringContent]::new($body, [System.Text.Encoding]::UTF8,"application/json")

    $task = $script:client.PostAsync($uri, $content)

    $action = [Action[System.Threading.Tasks.Task[HttpResponseMessage]]]{
        param($task)
        if ($task.Exception) {
            $script:output = "Error: $($task.Exception.GetBaseException().Message)"
            return
        }
        $responseObj = $task.GetAwaiter().GetResult()
        $script:response = $responseObj.choices[0].message.content
        $script:messages += @{ role = "assistant"; content = $script:response }
        $script:output = "AI: $script:response"
        Add-ChatLine $script:output
    }
    
    $task.ContinueWith($action, [System.Threading.Tasks.TaskContinuationOptions]::None)

    }


    catch {
        Add-ChatLine $_
    }
    
    <#>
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
    <#>
}

$btn.add_Click({
    $prompt = $txtBox.Text.Trim()

    if ([string]::IsNullOrWhiteSpace($prompt)) {
        return
    }

    Add-ChatLine "You: $prompt"
    $txtBox.Clear()
    $txtBox.Focus()
    AI($prompt)
})

$form.Controls.Add($panel)
$form.AcceptButton = $btn
$form.ActiveControl = $txtBox
[System.Windows.Forms.Application]::Run($form)

