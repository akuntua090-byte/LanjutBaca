# tool/release.ps1 (Windows PowerShell)
function Step($cmd) {
    Write-Host ">> $cmd"
    Invoke-Expression $cmd
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Gagal: $cmd"
        exit 1
    }
}

Step 'flutter analyze'
Step 'flutter test'
Step 'flutter build apk --release'
Step 'flutter build appbundle --release'

Write-Host "Build selesai:"
Write-Host "  APK: build/app/outputs/flutter-apk/app-release.apk"
Write-Host "  AAB: build/app/outputs/bundle/release/app-release.aab"
