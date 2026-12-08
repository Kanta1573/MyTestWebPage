# Export the Razor Pages site as static HTML (for opening Doc\index.html directly / GitHub Pages).
# Called from the post-build target in MyTestWebPage.csproj.
param(
    [Parameter(Mandatory)] [string]$AppDll,       # built MyTestWebPage.dll
    [Parameter(Mandatory)] [string]$ProjectDir,   # project folder (content root, contains wwwroot)
    [Parameter(Mandatory)] [string]$OutDir,       # output folder (contents are replaced)
    [int]$Port = 5099
)
$ErrorActionPreference = 'Stop'

# Route -> output file name
$pages = [ordered]@{ '/' = 'index.html'; '/Privacy' = 'privacy.html' }
$baseUrl = "http://localhost:$Port"

$OutDir = [IO.Path]::GetFullPath($OutDir)
$ProjectDir = [IO.Path]::GetFullPath($ProjectDir)
$wwwroot = Join-Path $ProjectDir 'wwwroot'

# Clean output folder (keep the folder itself)
if (Test-Path $OutDir) {
    Get-ChildItem $OutDir -Force | Remove-Item -Recurse -Force -Confirm:$false
}
else {
    New-Item -ItemType Directory $OutDir | Out-Null
}

# Copy static files from wwwroot
Copy-Item (Join-Path $wwwroot '*') $OutDir -Recurse -Force

# Start the app (Development so that static web assets such as the CSS bundle are served)
$env:ASPNETCORE_ENVIRONMENT = 'Development'
Remove-Item Env:ASPNETCORE_HOSTINGSTARTUPASSEMBLIES -ErrorAction SilentlyContinue
Remove-Item Env:DOTNET_STARTUP_HOOKS -ErrorAction SilentlyContinue
$proc = Start-Process -FilePath 'dotnet' -ArgumentList "`"$AppDll`"", '--urls', $baseUrl `
    -WorkingDirectory $ProjectDir -PassThru -WindowStyle Hidden

function Get-Utf8Text([string]$url) {
    $r = Invoke-WebRequest $url -UseBasicParsing
    return [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
}

try {
    # Wait until the server responds (max 30 s)
    $ready = $false
    for ($i = 0; $i -lt 60 -and -not $ready; $i++) {
        if ($proc.HasExited) { throw "App exited early (exit code $($proc.ExitCode))." }
        try { Invoke-WebRequest "$baseUrl/" -UseBasicParsing -TimeoutSec 2 | Out-Null; $ready = $true }
        catch { Start-Sleep -Milliseconds 500 }
    }
    if (-not $ready) { throw "App did not respond at $baseUrl." }

    # Scoped CSS bundle is generated at build time and is not in wwwroot: fetch it
    $bundle = 'MyTestWebPage.styles.css'
    Invoke-WebRequest "$baseUrl/$bundle" -UseBasicParsing -OutFile (Join-Path $OutDir $bundle)

    $utf8NoBom = New-Object Text.UTF8Encoding($false)
    foreach ($route in $pages.Keys) {
        $html = Get-Utf8Text "$baseUrl$route"
        # Import map points to fingerprinted file names that only the server knows: remove
        $html = [regex]::Replace($html, '(?s)\s*<script type="importmap">.*?</script>', '')
        # /path/name.<hash>.css -> path/name.css (relative, no fingerprint)
        $html = [regex]::Replace($html, '(href|src)="/([^"]+?)\.[a-z0-9]{10}((?:\.styles)?\.(?:css|js))"', '$1="$2$3"')
        # /path/name.css?v=... or /path/name.css -> path/name.css
        $html = [regex]::Replace($html, '(href|src)="/([^"/][^"?]*\.(?:css|js|ico|png|jpg|svg))(\?[^"]*)?"', '$1="$2"')
        # Page links -> .html files
        foreach ($k in $pages.Keys) { $html = $html.Replace("href=""$k""", "href=""$($pages[$k])""") }
        $html = $html.Replace("`r`n", "`n").Replace("`n", "`r`n")
        [IO.File]::WriteAllText((Join-Path $OutDir $pages[$route]), $html, $utf8NoBom)
    }
    # GitHub Pages: serve files as-is (skip Jekyll processing)
    [IO.File]::WriteAllText((Join-Path $OutDir '.nojekyll'), '', $utf8NoBom)
    Write-Host "Static site exported to $OutDir"
}
finally {
    if (-not $proc.HasExited) { Stop-Process -Id $proc.Id -Force }
}
