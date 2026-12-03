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

# headers
$headers = @{
    "Content-Type" = "application/json"
    "Authorization" = "Bearer $key"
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
        $model = Read-Host 'What model do you want to use?'

        # loop for config changing
        while($dialogfinished -ne 1){
            $changeconfig = Read-Host 'Do you want to change the config? y/n'
            
            if ($changeconfig -eq "y") {

                # exit loop
                $dialogfinished = 1

                # change model in config
                $config.Model = $model
                $config | ConvertTo-Yaml -OutFile ./config.yaml -Force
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

        # without this the loop doesnt work
        $dialogfinished = 0

    }

    # normal procedure
    else {

        # add message to history
        $messages += @{ role = "user"; content = $prompt }

        # new body
        $body = @{
            model = $model
            messages = $messages
        } | ConvertTo-Json

        #POST Request
        $requestreturn = Invoke-RestMethod -Uri ($ip + "/v1/chat/completions") -Method Post -Headers $headers -Body $body

        # Extract response
        $response = $requestreturn.choices[0].message.content

        # add response to history
        $messages += @{ role = "assistant"; content = $response }

        # Output
        $output = "AI: " + $response
        Write-Output ($output | ConvertFrom-Markdown -AsVT100EncodedString).VT100EncodedString.TrimEnd("`n")

    }
}
