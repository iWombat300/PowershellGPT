Install-Module powershell-yaml -Scope CurrentUser
Import-Module powershell-yaml

$configPath = ".\config.yaml"

if (Test-Path -Path $configPath -PathType Leaf) {

    Write-Output "Reading from Yaml"

    $config = Get-Content -Path ./config.yaml -Raw | ConvertFrom-Yaml

    $ip = $config.IP
    $key = $config.Key

} 
else {

    $ip = Read-Host 'What is your API Domain/IP?'
    $key = Read-Host 'What is your Key?'

    $newconfig = @{
        IP = $ip
        Key = $key
    }

    $newconfig | ConvertTo-Yaml -OutFile ./config.yaml -Force
    $config = $newconfig

}


$model = "auto"
$prompt = Read-Host 'Prompt'

$headers = @{
    "Content-Type" = "application/json"
    "Authorization" = "Bearer $key"
}

$body = @{
    model = $model
    messages = @(
        @{ role = "user"; content = $prompt }
    )
} | ConvertTo-Json

$requestreturn = Invoke-RestMethod -Uri ($ip + "/v1/chat/completions") -Method Post -Headers $headers -Body $body
$response = $requestreturn.choices[0].message.content
Write-Output $response