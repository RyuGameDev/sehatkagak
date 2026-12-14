param([int]$ServerId,[string]$Directory,[string]$FileName='host.jsonl')
$ErrorActionPreference='Stop'
$clock=[System.Diagnostics.Stopwatch]::StartNew()
$cpuCount=[Environment]::ProcessorCount
$before=@{}
$start=0
while ((Get-Process -Id $ServerId -ErrorAction SilentlyContinue) -and $clock.Elapsed.TotalSeconds -lt 640) {
  $now=$clock.Elapsed.TotalSeconds
  $table=@{}
  $next=@{}
  foreach($p in Get-Process) {
    if ($p.Id -eq 0) {continue}
    $key=switch -Regex ($p.ProcessName) {
      '^Godot' { 'Godot';break }
      '^ffmpeg$' {'FFmpeg';break}
      '^codex' {'Codex';break}
      '^chrome$|^msedge$' {'Browser';break}
      '^laras' {'Laras';break}
      '^node$' { if($p.Id -eq $ServerId){'NodeServer'}else{'NodeOther'};break }
      default {'Other'}
    }
    if (!$table.ContainsKey($key)) {$table[$key]=@{cpu=0;mb=0;count=0}}
    $group=$table[$key]
    $sec=$p.CPU
    $next[$p.Id]=$sec
    if ($null -ne $sec -and $null -ne $before[$p.Id] -and $now -gt $start) {
      $group.cpu+=[math]::Max(0.0,($sec-$before[$p.Id])*100/($now-$start)/$cpuCount)
    }
    $group.mb+=$p.WorkingSet64/1MB
    $group.count++
  }
  if ($start -gt 0) {
    $line=@{elapsed=$now;cores=$cpuCount;groups=$table} | ConvertTo-Json -Depth 5 -Compress
    Add-Content -LiteralPath (Join-Path $Directory $FileName) -Value $line -Encoding ascii
  }
  $before=$next
  $start=$now
  Start-Sleep -Milliseconds 1900
}
