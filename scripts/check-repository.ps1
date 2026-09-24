$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $repoRoot
try {
    $required = @(
        'AGENTS.md', 'README.md', 'project.yml', 'codemagic.yaml', '.github/workflows/ios-ci.yml',
        'docs/PRODUCT_SPEC.md', 'docs/IMPLEMENTATION_PLAN.md', 'docs/PROJECT_STATUS.md',
        'docs/DECISIONS.md', 'docs/KNOWN_ISSUES.md', 'docs/WINDOWS_ONLY_WORKFLOW.md',
        'docs/MANUAL_DEVICE_TESTS.md', 'docs/RELEASE_CHECKLIST.md',
        'docs/TESTFLIGHT_GUIDE.md', 'docs/APP_STORE_METADATA.md', 'docs/PRIVACY_POLICY.md',
        'docs/SUPPORT.md', 'docs/RELEASE_EVIDENCE.md', '.github/workflows/ios-release.yml',
        'scripts/release.py', 'scripts/codemagic-ci.sh', 'scripts/codemagic-release.sh', 'scripts/apple-setup.sh',
        'PocketRoll/App/PocketRollApp.swift'
    )
    foreach ($path in $required) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing required file: $path" }
    }

    git diff --check
    if ($LASTEXITCODE -ne 0) { throw 'Working-tree whitespace check failed.' }
    git diff --cached --check
    if ($LASTEXITCODE -ne 0) { throw 'Staged whitespace check failed.' }

    $tracked = @(git ls-files --cached --others --exclude-standard)
    if ($LASTEXITCODE -ne 0) { throw 'Cannot list repository files.' }
    $forbidden = $tracked | Where-Object {
        $_ -match '(?i)(^|/)(\.env($|\.)|AuthKey_|Secrets\.)|\.(p12|p8|pem|key|cer|mobileprovision|provisionprofile)$|(^|/)(DerivedData|artifacts)/|\.xcodeproj/'
    }
    if ($forbidden) { throw "Forbidden generated or sensitive paths: $($forbidden -join ', ')" }

    foreach ($path in $tracked) {
        if ($path -match '\.(md|swift|yml|py|ps1|sh|svg|json|plist|xcprivacy)$') {
            $utf8 = [System.Text.UTF8Encoding]::new($false, $true)
            [System.IO.File]::ReadAllText((Join-Path $repoRoot $path), $utf8) | Out-Null
        }
        if ($path -match '\.(plist|xcprivacy)$') {
            $readerSettings = [System.Xml.XmlReaderSettings]::new()
            $readerSettings.DtdProcessing = [System.Xml.DtdProcessing]::Ignore
            $readerSettings.XmlResolver = $null
            $reader = [System.Xml.XmlReader]::Create((Join-Path $repoRoot $path), $readerSettings)
            try { while ($reader.Read()) {} } finally { $reader.Dispose() }
        }
        if ($path -match '\.json$') {
            Get-Content -LiteralPath $path -Raw | ConvertFrom-Json | Out-Null
        }
    }
    Write-Output 'PASS: repository structure, whitespace, excluded paths, XML and JSON checks.'
    Write-Output 'These are static checks only. Apple compilation and simulator tests require macOS CI.'
} finally {
    Pop-Location
}
