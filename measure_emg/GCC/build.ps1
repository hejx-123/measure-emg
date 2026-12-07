# Build from PowerShell with .\GCC\build.ps1 [-ToolchainBin <directory>].
param([string]$ToolchainBin)
$ErrorActionPreference = 'Stop'

if (-not $ToolchainBin) {
    $compiler = Get-Command arm-none-eabi-gcc.exe -ErrorAction SilentlyContinue
    if ($compiler) {
        $ToolchainBin = Split-Path -Parent $compiler.Source
    } else {
        # Locate STM32CubeIDE in the default ST and CubeIDE install folders.
        $patterns = foreach ($drive in Get-PSDrive -PSProvider FileSystem) {
            foreach ($base in @('ST', '*cub*ide*', 'Program Files/STMicroelectronics')) {
                Join-Path $drive.Root "$base/STM32CubeIDE*/STM32CubeIDE/plugins/com.st.stm32cube.ide.mcu.externaltools.gnu-tools-for-stm32*/tools/bin"
            }
        }
        $ToolchainBin = Resolve-Path -Path $patterns -ErrorAction SilentlyContinue |
            Sort-Object Path -Descending | Select-Object -First 1 -ExpandProperty Path
    }
}
if (-not $ToolchainBin) { throw 'Install the Arm GNU Toolchain or pass its bin directory with -ToolchainBin.' }
$gcc = (Resolve-Path -LiteralPath (Join-Path $ToolchainBin 'arm-none-eabi-gcc.exe')).Path
$objcopy = (Resolve-Path -LiteralPath (Join-Path $ToolchainBin 'arm-none-eabi-objcopy.exe')).Path
$size = (Resolve-Path -LiteralPath (Join-Path $ToolchainBin 'arm-none-eabi-size.exe')).Path

function Invoke-BuildTool([string]$Tool, [string[]]$Arguments) {
    & $Tool @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Tool exited with code $LASTEXITCODE" }
}

Push-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
try {
    $build = 'GCC/build'
    New-Item -ItemType Directory -Path $build -Force | Out-Null
    $target = ([xml](Get-Content -Raw -LiteralPath 'MDK-ARM/measure_emg.uvprojx')).Project.Targets.Target
    $controls = $target.TargetOption.TargetArmAds.Cads.VariousControls
    $cpu = @('-mcpu=cortex-m3', '-mthumb')
    $flags = $cpu + @('-std=gnu11', '-Os', '-g', '-Wall', '-ffunction-sections', '-fdata-sections')
    foreach ($macro in $controls.Define.Split(',')) { $flags += "-D$macro" }
    foreach ($dir in $controls.IncludePath.Split(';')) { $flags += "-IMDK-ARM/$dir" }
    $objects = @()
    foreach ($file in $target.SelectNodes('Groups/Group/Files/File[FileType="1"]')) {
        if ($file.FileOption.CommonProperty.IncludeInBuild -eq '0') { continue }
        $object = "$build/$([IO.Path]::GetFileNameWithoutExtension($file.FileName)).o"
        Invoke-BuildTool $gcc ($flags + @('-c', "MDK-ARM/$($file.FilePath)", '-o', $object))
        $objects += $object
    }
    $startup = 'Drivers/CMSIS/Device/ST/STM32F1xx/Source/Templates/gcc/startup_stm32f103xb.s'
    Invoke-BuildTool $gcc ($cpu + @('-c', $startup, '-o', "$build/startup.o"))
    $output = "$build/measure_emg"
    # The CMSIS reset handler provides startup; newlib needs the init/fini stubs.
    $crti = & $gcc @cpu '-print-file-name=crti.o'
    $crtn = & $gcc @cpu '-print-file-name=crtn.o'
    Invoke-BuildTool $gcc ($cpu + @($crti) + $objects + @("$build/startup.o", $crtn, '-TGCC/STM32F103C8.ld',
        '-nostartfiles', '--specs=nano.specs', '--specs=nosys.specs', '-Wl,--gc-sections', "-Wl,-Map,$output.map", '-o', "$output.elf"))
    Invoke-BuildTool $objcopy @('-O', 'ihex', "$output.elf", "$output.hex")
    Invoke-BuildTool $objcopy @('-O', 'binary', "$output.elf", "$output.bin")
    Invoke-BuildTool $size @("$output.elf")
} finally {
    Pop-Location
}
