$configPath = ".\config.json"

if (Test-Path -Path $configPath -PathType Leaf) {

    Write-Output "Reading from json"

} 
else {

    $ip = Read-Host 'What is your API Domain/IP?'
    $key = Read-Host 'What is your Key?'

    $API = @{
        IP = $ip
     Key = $key
    }

    $API | ConvertTo-Json -Depth 10 | Set-Content -Path ".\config.json" -Encoding UTF8

}


$API = get-content config.json | convertfrom-json

$ip = $API[1]
$key = $API[0]

Write-Output $ip
Write-Output $key