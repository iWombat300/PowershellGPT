#requires -Version 7

# load winforms
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# create form
$form = New-Object System.Windows.Forms.Form
$form.Size = New-Object System.Drawing.Size(600, 400)
$form.Text = "PowershellGPT"
$form.BackColor = "#1E1E1E"
$form.ForeColor = "white"

# Create Panel
$panel = New-Object System.Windows.Forms.TableLayoutPanel
$panel.Dock = [System.Windows.Forms.DockStyle]::Fill
$panel.ColumnCount = 2
$panel.RowCount = 2

# Column and Row Sizes
$panel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent, 90)))
$panel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Absolute, 50)))
$panel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent, 90)))
$panel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 30)))

# Add chat
$Chat = New-Object System.Windows.Forms.RichTextBox
$Chat.Text = ""
$Chat.Dock = [System.Windows.Forms.DockStyle]::Fill
$Chat.ReadOnly = $true
$Chat.BackColor = "#1E1E1E"
$Chat.ForeColor = "white"
$panel.Controls.Add($Chat, 0, 0)
$panel.SetColumnSpan($Chat, 2)

# Add Input Box
$txtBox = New-Object System.Windows.Forms.TextBox
$txtBox.Dock = [System.Windows.Forms.DockStyle]::Fill
$txtBox.BackColor = "#1E1E1E"
$txtBox.ForeColor = "white"
$panel.Controls.Add($txtBox, 0, 1)

# Add Send Button
$btn = New-Object System.Windows.Forms.Button
$btn.Text = "Send"
$btn.Dock = [System.Windows.Forms.DockStyle]::Fill
$panel.Controls.Add($btn, 1, 1)


# add objects to form
$form.Controls.Add($panel)
$form.AcceptButton = $btn
$form.ActiveControl = $txtBox

# variables
$configPath = ".\config.yaml"
$script:config = @{}
$script:messages = @(@{ role = "system"; content = "you are a helpful assistant, made to answer any questions" })
$script:output = ""
$script:isProcessing = $false

# config loading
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

# Chatline Adder
function Add-ChatLine {
    param([string]$Text)

    $Chat.AppendText("$Text`r`n")
    $Chat.SelectionStart = $Chat.TextLength
    $Chat.ScrollToCaret()
}

# header
$script:headers = @{
    "Content-Type" = "application/json"
    "Authorization" = "Bearer $script:key"
}

# update model in variable and config file
function Update-ModelConfig {
    param (
        [Parameter(Mandatory, Position=0)]
        [string]$ModelIn
    )

    $script:model = $ModelIn
    $config = @{
        IP = $script:ip
        Key = $script:key
        Model = $script:model
    }
    $config | ConvertTo-Yaml -OutFile $configPath -Force
}

# make Button sent request
$btn.add_Click({
    $prompt = $txtBox.Text.Trim()

    # no input
    if ([string]::IsNullOrWhiteSpace($prompt)) {
        return
    }

    # model
    elseif ($prompt -eq "/model") {
        $script:form.Enabled = $false

        # ModelMenu
        # Form
        $script:formModel = New-Object System.Windows.Forms.Form
        $script:formModel.Size = New-Object System.Drawing.Size(450, 300)
        $script:formModel.Text = "Model Selector"
        $script:formModel.BackColor = "#1E1E1E"
        $script:formModel.ForeColor = "white"

        # Panel
        $panelModel = New-Object System.Windows.Forms.TableLayoutPanel
        $panelModel.Dock = [System.Windows.Forms.Dockstyle]::Fill
        $panelModel.ColumnCount = 5
        $panelModel.RowCount = 6

        # Column and Row Sizes
        $panelModel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent, 40)))
        $panelModel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Absolute, 100)))
        $panelModel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Absolute, 30)))
        $panelModel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Absolute, 100)))
        $panelModel.ColumnStyles.Add((New-Object System.Windows.Forms.ColumnStyle([System.Windows.Forms.SizeType]::Percent, 40)))
        $panelModel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent, 35)))
        $panelModel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 30)))
        $panelModel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 30)))
        $panelModel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 15)))
        $panelModel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Absolute, 30)))
        $panelModel.RowStyles.Add((New-Object System.Windows.Forms.RowStyle([System.Windows.Forms.SizeType]::Percent, 45)))

        # Text Label
        $Modeldialoglabel = New-Object System.Windows.Forms.Label
        $Modeldialoglabel.Text = "Please enter the Model you want to use"
        $Modeldialoglabel.Dock = [System.Windows.Forms.DockStyle]::Fill
        $Modeldialoglabel.BackColor = "#1E1E1E"
        $Modeldialoglabel.ForeColor = "white"
        $panelModel.Controls.Add($Modeldialoglabel, 1,1)
        $panelModel.SetColumnSpan($Modeldialoglabel, 3)

        # Model Input
        $script:ModelInput = New-Object System.Windows.Forms.TextBox
        $script:ModelInput.Dock = [System.Windows.Forms.DockStyle]::Fill
        $script:ModelInput.BackColor = "#1E1E1E"
        $script:ModelInput.ForeColor = "white"
        $panelModel.Controls.Add($script:ModelInput,1,2)
        $panelModel.SetColumnSpan($script:ModelInput, 3)

        # Cancel Button
        $CancelModelDialog = New-Object System.Windows.Forms.Button
        $CancelModelDialog.Text = "Cancel"
        $CancelModelDialog.add_Click({
            $Script:form.Enabled = $true
            $script:formModel.Dispose()
            $script:formModel = $null
        })
        $panelModel.Controls.Add($CancelModelDialog, 1,4)

        # Confirm Button
        $ConfirmModelDialog = New-Object System.Windows.Forms.Button
        $ConfirmModelDialog.Text = "Confirm"
        $ConfirmModelDialog.add_Click({
            $ModelINP = $script:ModelInput.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($ModelINP)) {
                return
            }
            $Script:form.Enabled = $true
            Update-ModelConfig $ModelINP
            $script:formModel.Dispose()
            $script:formModel = $null
        })
        $panelModel.Controls.Add($ConfirmModelDialog, 3,4)
        
        # add objects to form
        $script:formModel.Controls.Add($panelModel)
        $script:formModel.ControlBox = $false
        $script:formModel.add_FormClosing({
            if($_.CloseReason -eq 'UserClosing'){
                $_.Cancel = $true
            }
        })
        $script:formModel.Show()

        return
    }

    #UI update
    Add-ChatLine "You: $prompt"
    $txtBox.Clear()
    $txtBox.Focus()

    # add message to history
    $script:messages += @{ role = "user"; content = $prompt }

    # build body
    $body = @{
        model = $script:model
        messages = $script:messages
    } | ConvertTo-Json -Depth 10
    
    # async request in a new powershell runtime
    $ps = [powershell]::Create()
    [void]$ps.AddScript({
        param (
            $ip, $headers, $body
        )

        # send request 
        $r = Invoke-RestMethod -Uri ($ip + "/v1/chat/completions") -Method Post -Headers $headers -Body $body -ContentType "application/json; charset=utf-8"
        $r.choices[0].message.content

        # pass Argument³
    }).AddArgument($Script:ip).AddArgument($script:headers).AddArgument($body)

    # start request
    $script:handle = $ps.BeginInvoke()

    # timer for adding Chatline in main thread
    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 200
    $timer.Tag = @{ Ps = $ps; Handle = $handle }  #save state in timer

    $timer.Add_Tick({
        param($sender, $e)  
        $state = $sender.Tag

        # request not finished yet
        if (-not $state.Handle.IsCompleted) { return }

        # stop timer
        $sender.Stop()
        try {
            #Get API response
            $res = $state.Ps.EndInvoke($state.Handle)

            # read errors in POST request
            if ($state.Ps.Streams.Error.Count -gt 0) { throw $state.Ps.Streams.Error[0] }

            # add response to history and display it
            $text = ($res | Out-String).Trim()
            $script:messages += @{ role = "assistant"; content = $text }
            Add-ChatLine "AI: $text"

        } catch {
            
            # error message
            Add-ChatLine "Error: $_"
        } finally {

            # dispose Powershell and timer
            $state.Ps.Dispose()
            $sender.Dispose()
        }
    })

    # start timer
    $timer.Start()

})


# run the whole thing
[System.Windows.Forms.Application]::Run($form)
if ($formModel){$formModel.Dispose()}