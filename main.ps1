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

Write-Output $ip
Write-Output $key