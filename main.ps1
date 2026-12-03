Install-Module powershell-yaml -Scope CurrentUser
Import-Module powershell-yaml
$configPath = ".\config.yaml"
$one = 1

# Test for config

if (Test-Path -Path $configPath -PathType Leaf) {

    #read config

    Write-Output "Reading config"

    $config = Get-Content -Path $configPath -Raw | ConvertFrom-Yaml

    $ip = $config.IP
    $key = $config.Key
    $model = $config.Model

} 
else {

    #create config

    $ip = Read-Host 'What is your API Domain/IP?'
    $key = Read-Host 'What is your Key?'
    $model = Read-Host 'What model do you want to use?'

    $newconfig = @{
        IP = $ip
        Key = $key
        Model = $model
    }

    $newconfig | ConvertTo-Yaml -OutFile ./config.yaml -Force
    $config = $newconfig

}

#model and header


$headers = @{
    "Content-Type" = "application/json"
    "Authorization" = "Bearer $key"
}


# prompt
# $prompt = Read-Host 'Prompt'

 $messages = @(@{ role = "system"; content = "you are a helpful assistant, made to answer any questions" })

while ($one -eq 1){

    $prompt = Read-Host 'You'
    if ($prompt -eq "/exit") {
        Exit
    }
    elseif ($prompt -eq "/model") {
        $model = Read-Host 'What model do you want to use?'

        while($dialogfinished -ne 1){
            $changeconfig = Read-Host 'Do you want to change the config? y/n'
            if ($changeconfig -eq "y") {
                $dialogfinished = 1
                $config.Model = $model
                $config | ConvertTo-Yaml -OutFile ./config.yaml -Force
            }
            elseif ($changeconfig -eq "n") {
                $dialogfinished = 1
            }
            else {
                Write-Output "Please answer with y/n"
            }
        }
        $dialogfinished = 0
    }
    else {
        $messages += @{ role = "user"; content = $prompt }
            $body = @{
            model = $model
            messages = $messages
        } | ConvertTo-Json

        #POST Request
        $requestreturn = Invoke-RestMethod -Uri ($ip + "/v1/chat/completions") -Method Post -Headers $headers -Body $body

        #Response handling
        $response = $requestreturn.choices[0].message.content
        $messages += @{ role = "assistant"; content = $response }
        $output = "AI: " + $response
        Write-Output ($output | ConvertFrom-Markdown -AsVT100EncodedString).VT100EncodedString

    }
}
