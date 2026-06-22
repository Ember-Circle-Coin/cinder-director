Param(
    [string]$Prompt = "Sovereign AI activation sequence complete.",
    [string]$OutputName = "cinder_broadcast.mp4",
    [string]$MusCoreColor = "0xFF4500",
    [string]$CutStart = "",      # e.g. "00:00:02" - trim start point
    [string]$CutDuration = "",   # e.g. "00:00:03" - trim length
    [string[]]$AppendClips = @() # e.g. @("intro.mp4","outro.mp4") - clips to join after output
)

Write-Host "[1/4] INITIALIZING COGNITIVE INTERFACE..." -ForegroundColor Blue
$ScriptText = $Prompt
Write-Host ">> Narrative locked: $ScriptText" -ForegroundColor Gray

Write-Host "[2/4] CALLING ACOUSTIC LAYER..." -ForegroundColor Yellow
$AudioFile = "voice_output.mp3"

# Dynamic duration based on actual audio length
$Duration = (ffprobe -i $AudioFile -show_entries format=duration -v quiet -of csv="p=0")
Write-Host ">> Audio duration detected: $Duration sec" -ForegroundColor Gray

Write-Host "[3/4] GENERATING CHROMATIC FRAMES (10-COLOR FREQUENCY)..." -ForegroundColor Green
$VisualTrack = "canvas_freq.mp4"
ffmpeg -y -f lavfi -i color=c=$MusCoreColor`:s=1920x1080`:r=30 -t $Duration -pix_fmt yuv420p $VisualTrack

Write-Host "[4/4] MUXING PARALLEL STACK..." -ForegroundColor Magenta
ffmpeg -y -i $VisualTrack -i $AudioFile -c:v libx264 -tune stillimage -c:a aac -b:a 192k -pix_fmt yuv420p -shortest $OutputName

# ─────────────────────────────────────────────────────────────
# CUT: trim the output if -CutStart/-CutDuration provided
# ─────────────────────────────────────────────────────────────
if ($CutStart -ne "" -and $CutDuration -ne "") {
    Write-Host "[CUT] Trimming $OutputName from $CutStart for $CutDuration..." -ForegroundColor Cyan
    $TrimmedName = "trimmed_$OutputName"
    ffmpeg -y -i $OutputName -ss $CutStart -t $CutDuration -c copy $TrimmedName
    $OutputName = $TrimmedName
    Write-Host ">> Trimmed output: $OutputName" -ForegroundColor Cyan
}

# ─────────────────────────────────────────────────────────────
# ADD: concatenate additional clips after the output
# ─────────────────────────────────────────────────────────────
if ($AppendClips.Count -gt 0) {
    Write-Host "[ADD] Appending clips: $($AppendClips -join ', ')..." -ForegroundColor Cyan
    $ListFile = "concat_list.txt"
    "file '$OutputName'" | Out-File -Encoding ascii $ListFile
    foreach ($clip in $AppendClips) {
        "file '$clip'" | Add-Content -Encoding ascii $ListFile
    }
    $FinalName = "final_$OutputName"
    ffmpeg -y -f concat -safe 0 -i $ListFile -c copy $FinalName
    $OutputName = $FinalName
    Write-Host ">> Final concatenated output: $OutputName" -ForegroundColor Cyan
}

Write-Host "`n[SUCCESS] OUTPUT CREATED: $OutputName" -ForegroundColor Green
