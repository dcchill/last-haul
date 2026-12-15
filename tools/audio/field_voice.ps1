# Offline source stems. The runtime plays only the processed takes.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$voice = New-Object System.Speech.Synthesis.SpeechSynthesizer
$voice.SelectVoice('Microsoft David Desktop')
$voice.Rate = -1
$stems = New-Item -Force -ItemType Directory -Path .tmp/field
$catalogue = Get-Content -Raw data/radio.json | ConvertFrom-Json
try {
    foreach ($entry in $catalogue.events.PSObject.Properties) {
        if ($entry.Value.sender -ne 'overseer') { continue }
        $voice.SetOutputToWaveFile((Join-Path $stems.FullName ($entry.Name + '.wav')))
        $voice.Speak($entry.Value.text)
        $voice.SetOutputToNull()
    }
} finally {
    $voice.Dispose()
}
python tools/audio/field_mix.py
