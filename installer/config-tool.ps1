[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('read', 'write')]
    [string]$Mode,

    [Parameter(Mandatory = $true)]
    [string]$Path,

    [Parameter(Mandatory = $true)]
    [string]$IniPath
)

$ErrorActionPreference = 'Stop'

function Stop-WithMessage {
    param(
        [Parameter(Mandatory = $true)][string]$Message,
        [Parameter(Mandatory = $true)][int]$Code
    )
    [Console]::Error.WriteLine($Message)
    exit $Code
}

function Get-ConfigValue {
    param(
        [object]$Config,
        [string]$Name,
        [object]$Default
    )
    if ($null -eq $Config) {
        return $Default
    }
    $property = $Config.PSObject.Properties[$Name]
    if (($null -eq $property) -or ($null -eq $property.Value)) {
        return $Default
    }
    return $property.Value
}

function ConvertTo-IniValue {
    param([object]$Value)
    return ([string]$Value) -replace "`r|`n", ' '
}

if ($Mode -eq 'read') {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        Stop-WithMessage "Config tidak ditemukan: $Path" 2
    }

    try {
        $config = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
    }
    catch {
        Stop-WithMessage "JSON config tidak valid: $($_.Exception.Message)" 3
    }

    if ($null -eq $config) {
        Stop-WithMessage 'JSON config kosong atau bukan objek.' 3
    }

    $fullscreen = [bool](Get-ConfigValue $config 'fullscreen' $true)
    $manualEntry = [bool](Get-ConfigValue $config 'manual_entry_enabled' $true)
    $manualEntryVisible = [bool](Get-ConfigValue $config 'manual_entry_visible' $false)
    $cameraIndex = Get-ConfigValue $config 'camera_index' 0

    $lines = @(
        '[config]',
        ('crm_base_url=' + (ConvertTo-IniValue (Get-ConfigValue $config 'crm_base_url' ''))),
        ('username=' + (ConvertTo-IniValue (Get-ConfigValue $config 'username' ''))),
        ('password=' + (ConvertTo-IniValue (Get-ConfigValue $config 'password' ''))),
        ('scanner_port=' + (ConvertTo-IniValue (Get-ConfigValue $config 'scanner_port' ''))),
        ('camera_index=' + (ConvertTo-IniValue $cameraIndex)),
        ('fullscreen=' + $(if ($fullscreen) { '1' } else { '0' })),
        ('manual_entry_enabled=' + $(if ($manualEntry) { '1' } else { '0' })),
        ('manual_entry_visible=' + $(if ($manualEntryVisible) { '1' } else { '0' }))
    )

    $encoding = New-Object System.Text.UnicodeEncoding($false, $true)
    [System.IO.File]::WriteAllText($IniPath, (($lines -join "`r`n") + "`r`n"), $encoding)
    exit 0
}

if ($Mode -eq 'write') {
    if (-not (Test-Path -LiteralPath $IniPath -PathType Leaf)) {
        Stop-WithMessage "File nilai installer tidak ditemukan: $IniPath" 4
    }

    $values = @{}
    foreach ($line in Get-Content -LiteralPath $IniPath) {
        if ($line -match '^\s*([^=]+?)\s*=(.*)$') {
            $values[$matches[1]] = $matches[2]
        }
    }

    $url = [string]$values['crm_base_url']
    if ([string]::IsNullOrWhiteSpace($url)) {
        Stop-WithMessage 'crm_base_url wajib diisi.' 5
    }
    if ($url.Trim() -notmatch '^https?://') {
        Stop-WithMessage 'crm_base_url harus diawali http:// atau https://.' 6
    }

    $username = [string]$values['username']
    $password = [string]$values['password']
    if ([string]::IsNullOrWhiteSpace($username) -and -not [string]::IsNullOrEmpty($password)) {
        Stop-WithMessage 'Password diisi tanpa username.' 7
    }
    if (-not [string]::IsNullOrWhiteSpace($username) -and [string]::IsNullOrEmpty($password)) {
        Stop-WithMessage 'Username diisi tanpa password.' 8
    }

    $cameraIndex = 0
    if (-not [int]::TryParse([string]$values['camera_index'], [ref]$cameraIndex) -or ($cameraIndex -lt 0)) {
        Stop-WithMessage 'camera_index harus berupa angka 0 atau lebih.' 9
    }

    $scannerPort = [string]$values['scanner_port']
    $config = [ordered]@{
        version              = 1
        crm_base_url         = $url.Trim()
        username             = $(if ([string]::IsNullOrWhiteSpace($username)) { $null } else { $username })
        password             = $(if ([string]::IsNullOrEmpty($password)) { $null } else { $password })
        scanner_port         = $(if ([string]::IsNullOrWhiteSpace($scannerPort)) { $null } else { $scannerPort })
        camera_index         = $cameraIndex
        fullscreen           = ([string]$values['fullscreen'] -eq '1')
        manual_entry_enabled = ([string]$values['manual_entry_enabled'] -eq '1')
        manual_entry_visible = ([string]$values['manual_entry_visible'] -eq '1')
    }

    $parent = Split-Path -Parent $Path
    if (-not [string]::IsNullOrEmpty($parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }

    $json = $config | ConvertTo-Json -Depth 5
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, ($json + "`n"), $utf8)
    exit 0
}
