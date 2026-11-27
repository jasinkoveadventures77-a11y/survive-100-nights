# Builds Survive100Nights.rbxlx from the src folder, so you can open it in Roblox Studio.
# Run:  powershell -ExecutionPolicy Bypass -File build.ps1
# (Rojo isn't required. If you have Rojo, you can also use: rojo build -o Survive100Nights.rbxlx)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$out = Join-Path $root 'Survive100Nights.rbxlx'
$sb = New-Object System.Text.StringBuilder
$script:ref = 0

function Get-Ref { $script:ref++; return "RBX$($script:ref)" }

function Add-Line([string]$s) { [void]$sb.AppendLine($s) }

function Escape-Xml([string]$s) { return [System.Security.SecurityElement]::Escape($s) }

function Add-ScriptItem([string]$file) {
    $name = [System.IO.Path]::GetFileName($file)
    if ($name -like '*.server.luau') { $class = 'Script'; $base = $name -replace '\.server\.luau$', '' }
    elseif ($name -like '*.client.luau') { $class = 'LocalScript'; $base = $name -replace '\.client\.luau$', '' }
    else { $class = 'ModuleScript'; $base = $name -replace '\.luau$', '' }
    $src = [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::UTF8)
    $src = $src.Replace(']]>', ']]]]><![CDATA[>')
    Add-Line "<Item class=`"$class`" referent=`"$(Get-Ref)`"><Properties>"
    Add-Line "<string name=`"Name`">$(Escape-Xml $base)</string>"
    Add-Line "<ProtectedString name=`"Source`"><![CDATA[$src]]></ProtectedString>"
    Add-Line "</Properties></Item>"
}

function Add-Folder([string]$name, [string]$dir) {
    Add-Line "<Item class=`"Folder`" referent=`"$(Get-Ref)`"><Properties><string name=`"Name`">$(Escape-Xml $name)</string></Properties>"
    Add-Children $dir
    Add-Line "</Item>"
}

function Add-Children([string]$dir) {
    foreach ($f in Get-ChildItem -LiteralPath $dir -File -Filter '*.luau' | Sort-Object Name) { Add-ScriptItem $f.FullName }
    foreach ($d in Get-ChildItem -LiteralPath $dir -Directory | Sort-Object Name) { Add-Folder $d.Name $d.FullName }
}

function Open-Service([string]$class) {
    Add-Line "<Item class=`"$class`" referent=`"$(Get-Ref)`"><Properties><string name=`"Name`">$class</string></Properties>"
}

Add-Line '<roblox xmlns:xmime="http://www.w3.org/2005/05/xmlmime" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="http://www.roblox.com/roblox.xsd" version="4">'

Open-Service 'Workspace'; Add-Line '</Item>'

Open-Service 'ReplicatedStorage'
Add-Folder 'Shared' (Join-Path $root 'src\shared')
Add-Line '</Item>'

Open-Service 'ServerScriptService'
Add-Folder 'Server' (Join-Path $root 'src\server')
Add-Line '</Item>'

Open-Service 'StarterPlayer'
Open-Service 'StarterPlayerScripts'
Add-Folder 'Client' (Join-Path $root 'src\client')
Add-Line '</Item>'
Add-Line '</Item>'

Add-Line "<Item class=`"TextChatService`" referent=`"$(Get-Ref)`"><Properties><string name=`"Name`">TextChatService</string><token name=`"ChatVersion`">1</token></Properties></Item>"

Add-Line '</roblox>'

[System.IO.File]::WriteAllText($out, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Done: $out"
