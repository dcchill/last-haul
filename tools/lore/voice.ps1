# Same offline System.Speech source pipeline as tools/audio/field_voice.ps1.
# Run from the project root, then run mix.py and import the resulting Oggs.
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Speech
$folder = New-Item -Force -ItemType Directory -Path .tmp/lore_voice
$entries = Get-Content -LiteralPath data/lore/evidence.json -Raw -Encoding utf8 | ConvertFrom-Json
$speaker = New-Object System.Speech.Synthesis.SpeechSynthesizer
$announcers = @("qw_relocation", "qw_dc", "qw_jars", "qw_visitors", "qw_interview",
    "qw_carbon", "qw_cable_call", "qw_ledger", "qw_north", "qw_bench", "qw_berth")
try {
    foreach ($row in $entries) {
        if ($row.kind -ne "radio") { continue }
        if ($row.id -notmatch '^qw_[a-z0-9_]+$') { throw "Invalid radio ID" }
        $name = if ($row.id -in $announcers) { "Zira" } else { "David" }
        $speaker.SelectVoice("Microsoft $name Desktop")
        $speaker.Rate = if ($row.id -eq "qw_last") { -2 } elseif ($row.mode -eq "current") { 0 } else { -1 }
        $speaker.SetOutputToWaveFile((Join-Path $folder.FullName ($row.id + ".wav")))
        $text = $row.body.Replace("HELIX","Helix").Replace("EDEN","Eden").Replace("Dr. ","Doctor ")
        $speaker.Speak($text)
        $speaker.SetOutputToNull()
        Write-Output "$($row.id) $name"
    }
} finally {
    $speaker.Dispose()
}
