#requires -Version 7

# TUI
# Install-Module Microsoft.PowerShell.ConsoleGuiTools -Scope CurrentUser
# $module = (Get-Module Microsoft.PowerShell.ConsoleGuiTools -List).ModuleBase
# Add-Type -Path (Join-Path $module 'Terminal.Gui.dll')

# yaml support
Install-Module powershell-yaml -Scope CurrentUser
Import-Module powershell-yaml

# some variables
$configPath = ".\config.yaml"

# Test for config
if (Test-Path -Path $configPath -PathType Leaf) {

    # read config
    Write-Output "Reading config"
    $config = Get-Content -Path $configPath -Raw | ConvertFrom-Yaml

    # extract values from config
    $ip = $config.IP
    $key = $config.Key
    $model = $config.Model

} 
else {

    #ask questions
    $ip = Read-Host 'What is your API Domain/IP?'
    $key = Read-Host 'What is your Key?'
    $model = Read-Host 'What model do you want to use?'

    # save config
    $config = @{
        IP = $ip
        Key = $key
        Model = $model
    }

    # write to config file
    $config | ConvertTo-Yaml -OutFile ./config.yaml -Force

}

# TUI
#[Terminal.Gui.Application]::Init()
#$window = [Terminal.Gui.Window]::new()
#$window.Title = "PowershellGPT"

# headers
$headers = @{
    "Content-Type" = "application/json"
    "Authorization" = "Bearer $key"
}

# functions

function AI {
    param ($promptf)
            # add message to history
        $script:messages += @{ role = "user"; content = $promptf }

        # new body
        $body = @{
            model = $model
            messages = $messages
        } | ConvertTo-Json

        #POST Request
        $script:requestreturn = Invoke-RestMethod -Uri ($ip + "/v1/chat/completions") -Method Post -Headers $headers -Body $body
                
        # Extract response
        $script:response = $requestreturn.choices[0].message.content

        # add response to history
        $script:messages += @{ role = "assistant"; content = $response }

        # Output
        $script:output = "AI: " + $response
}

function modelSelect {
    param ($modelf)
    $script:model = $modelf
        # loop for config changing
        while($dialogfinished -ne 1){
            $changeconfig = Read-Host 'Do you want to change the config? y/n'
            
            if ($changeconfig -eq "y") {

                # exit loop
                $dialogfinished = 1

                # change model in config
                $script:config.Model = $model
                $script:config | ConvertTo-Yaml -OutFile ./config.yaml -Force
            }
            elseif ($changeconfig -eq "n") {
                
                # exit loop
                $dialogfinished = 1
            }
            else {

                # no valid answer
                Write-Output "Please answer with y/n"
            }
        }
    
}


# system prompt
 $messages = @(@{ role = "system"; content = "you are a helpful assistant, made to answer any questions" })

# infinite chat loop
while ($true){

    # input
    $prompt = Read-Host 'You'

    # exit
    if ($prompt -eq "/exit") {
        Exit
    }

    # model selector
    elseif ($prompt -eq "/model") {
        modelSelect(Read-Host 'What model do you want to use?')
    }

    # normal procedure
    else {
        AI($prompt)
        Write-Output ($output | ConvertFrom-Markdown -AsVT100EncodedString).VT100EncodedString.TrimEnd("`n")

    }
}
