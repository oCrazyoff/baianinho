# Cria a chave que assina o app Android e guarda uma cópia nos segredos do GitHub, para o
# GitHub Actions assinar cada versão. Rode uma vez só, no seu PC:
#   powershell -ExecutionPolicy Bypass -File tools\android_key.ps1
# A chave fica em Documentos\TacoTorto-chave-android, fora do repositório. Guarde uma cópia
# dessa pasta: sem ela o app não atualiza mais por cima, e quem tem o jogo perde o progresso.
$ErrorActionPreference = 'Stop'
$repo = 'oCrazyoff/baianinho'
$folder = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'TacoTorto-chave-android'
$key = Join-Path $folder 'tacotorto.keystore'
$note = Join-Path $folder 'senha.txt'

$gh = (Get-Command gh -ErrorAction SilentlyContinue).Source
if (-not $gh) { $gh = "$env:ProgramFiles\GitHub CLI\gh.exe" }
$keytool = Get-ChildItem "$env:ProgramFiles\Java\*\bin\keytool.exe" | Select-Object -Last 1 -ExpandProperty FullName
if (-not (Test-Path $gh) -or -not $keytool) { throw 'Faltou o GitHub CLI ou o Java.' }

if (Test-Path $key) {
	Write-Host 'A chave ja existe: vou usar a mesma.'
	$password = (Get-Content $note -Raw).Trim()
} else {
	New-Item -ItemType Directory -Force $folder | Out-Null
	$bytes = New-Object byte[] 24
	[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
	$password = -join ($bytes | ForEach-Object { $_.ToString('x2') })
	Set-Content $note $password -Encoding ascii
	$env:TT_PASS = $password
	& $keytool -genkeypair -keystore $key -storetype PKCS12 -alias tacotorto -keyalg RSA -keysize 4096 -validity 20000 -dname 'CN=Taco Torto' '-storepass:env' TT_PASS
	Remove-Item Env:TT_PASS
	if ($LASTEXITCODE -ne 0) { throw 'O keytool falhou.' }
}
& $gh secret set ANDROID_KEYSTORE_BASE64 --repo $repo --body ([Convert]::ToBase64String([IO.File]::ReadAllBytes($key)))
if ($LASTEXITCODE -ne 0) { throw 'O GitHub nao aceitou a chave.' }
& $gh secret set ANDROID_KEYSTORE_PASSWORD --repo $repo --body $password
if ($LASTEXITCODE -ne 0) { throw 'O GitHub nao aceitou a senha.' }
Write-Host "Pronto! Chave guardada em $folder e no GitHub."
