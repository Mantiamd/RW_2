# Mission hook for the playertraits probe (test-run.ps1 -MissionHook): gives RW_Test's Player Options module
# non-default Eden values for its traits, written into mission.sqm the way Eden saves them, so the probe tests the
# real Eden attribute path. Values: camouflage 0.3, audibility 0.4. Its only argument is the mission copy's folder.
param([Parameter(Mandatory = $true)][string]$MissionDir)
$ErrorActionPreference = "Stop"
$sqm = Join-Path $MissionDir "mission.sqm"
$text = [IO.File]::ReadAllText($sqm)
$marker = 'type="RW_Core_PlayerOptions";'
$count = ([regex]::Matches($text, [regex]::Escape($marker))).Count
if ($count -ne 1) { Write-Output "expected one Player Options module in mission.sqm, found $count"; exit 1 }

function Get-Attr([int]$i, [string]$name, [double]$value) {
    $v = $value.ToString([Globalization.CultureInfo]::InvariantCulture)
    return @"
				class Attribute$i
				{
					property="RW_Core_PlayerOptions_$name";
					expression="_this setVariable ['$name', _value, true];";
					class Value
					{
						class data
						{
							singleType="SCALAR";
							value=$v;
						};
					};
				};
"@
}
$attrs = (Get-Attr 0 "CamouflageCoef" 0.3) + "`r`n" + (Get-Attr 1 "AudibleCoef" 0.4)
$block = "$marker`r`n`t`t`tclass CustomAttributes`r`n`t`t`t{`r`n$attrs`r`n`t`t`t`tnAttributes=2;`r`n`t`t`t};"
$text = $text.Replace($marker, $block.Replace("`r`n", "`n"))
[IO.File]::WriteAllText($sqm, $text, (New-Object Text.UTF8Encoding $false))
Write-Output "Player Options module given CamouflageCoef 0.3 and AudibleCoef 0.4"
