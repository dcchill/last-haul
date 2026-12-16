$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$destination = New-Item -ItemType Directory -Force assets/events
$voice = New-Object System.Speech.Synthesis.SpeechSynthesizer
try {
    $voice.SelectVoice('Microsoft David Desktop')
    $voice.Rate = 1
    $data = Get-Content -Raw data/radio.json | ConvertFrom-Json
    foreach ($id in 'rl_warn','rl_last','rl_pass','rl_abort','rl_inbound','rl_clear') {
        $voice.SetOutputToWaveFile((Join-Path $destination.FullName "$id.wav"))
        $voice.Speak($data.events.$id.text)
        $voice.SetOutputToNull()
    }
} finally {
    $voice.Dispose()
}
