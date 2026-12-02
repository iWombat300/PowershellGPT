Install-Module powershell-yaml -Scope CurrentUser
Import-Module powershell-yaml
$configPath = ".\config.yaml"

# Test for config

if (Test-Path -Path $configPath -PathType Leaf) {

    #read config

    Write-Output "Reading from Yaml"

    $config = Get-Content -Path ./config.yaml -Raw | ConvertFrom-Yaml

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
$prompt = Read-Host 'Prompt'

$messages = @(@{ role = "user"; content = $prompt })

while ($prompt -ne "/exit"){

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
    Write-Output $output

    #next prompt
    $prompt = Read-Host 'You'
    $messages += @{ role = "user"; content = $prompt }

}
