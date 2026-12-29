param([string]$Game = 'C:\Program Files (x86)\Steam\steamapps\common\ProjectZomboid')
$ErrorActionPreference = 'Stop'
$build = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))
javac -d $build.FullName "$PSScriptRoot\Check.java"
if ($LASTEXITCODE) { throw 'Falha ao compilar Check.java' }
Push-Location $Game
try {
    & ".\jre64\bin\java.exe" -cp "$($build.FullName);projectzomboid.jar" Check "$PSScriptRoot\init.lua" "media\lua\shared\ISBaseObject.lua" "media\lua\shared\TimedActions\ISBaseTimedAction.lua" "$PSScriptRoot\mock.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\shared\ZBayEconomy.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\shared\ZBayStock.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\shared\ZBayPostOffices.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\shared\ZBayDelivery.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayEconomyPanel.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\shared\ZBayMarket.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\shared\ZBayMotors.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\shared\SpiffosJackpot.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayBank.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\SpiffosJackpotPanel.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayMotorsPanel.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayMarketPanel.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayBankPanel.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayCatalog.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayOrders.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayAddressPanel.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayOrderPanel.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayShop.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\client\ZBayComputer.lua" "$PSScriptRoot\motors-mock.lua" "$PSScriptRoot\cases.lua" "$PSScriptRoot\motors-cases.lua" "$PSScriptRoot\jackpot-cases.lua" "$PSScriptRoot\economy-cases.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\server\ZBayLoot.lua" "$PSScriptRoot\loot-cards.lua" "$PSScriptRoot\loot-events.lua" "$PSScriptRoot\stock-cases.lua" "$PSScriptRoot\delivery-cases.lua" "$PSScriptRoot\server-init.lua" "$PSScriptRoot\..\ZBAY_B42\42\media\lua\server\ZBayMarketServer.lua" "$PSScriptRoot\server-cases.lua" "$PSScriptRoot\motors-server.lua" "$PSScriptRoot\jackpot-server.lua" "$PSScriptRoot\economy-server.lua" "$PSScriptRoot\stock-server.lua" "$PSScriptRoot\delivery-server.lua"
    if ($LASTEXITCODE) { throw 'Falha nos testes Kahlua' }
} finally {
    Pop-Location
    Remove-Item -LiteralPath "$($build.FullName)\Check.class" -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $build.FullName
}
