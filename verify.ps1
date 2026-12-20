# verify.ps1 - 对 STM32F407 + ST7789 裸机工程做静态自检
$ErrorActionPreference = "Stop"
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$c   = Get-Content (Join-Path $dir "bare_stm32f4_st7789.c") -Raw
$s   = Get-Content (Join-Path $dir "startup_stm32f407.s")    -Raw
$ld  = Get-Content (Join-Path $dir "stm32f407.ld")           -Raw
$fail = 0
function Check([string]$name, [bool]$ok, [string]$detail = "") {
    if ($ok) { Write-Host ("PASS  " + $name + $(if ($detail) { "  [$detail]" } else { "" })) }
    else     { $script:fail++; Write-Host ("FAIL  " + $name + $(if ($detail) { "  [$detail]" } else { "" })) -ForegroundColor Red }
}

# --- 寄存器地址 / 偏移（STM32F407 参考手册 RM0090）---
Check "RCC_BASE=0x40023800" ($c -match '#define\s+RCC_BASE\s+0x40023800U')
Check "GPIOA_BASE=0x40020000" ($c -match '#define\s+GPIOA_BASE\s+0x40020000U')
Check "GPIOB_BASE=0x40020400" ($c -match '#define\s+GPIOB_BASE\s+0x40020400U')
Check "USART1_BASE=0x40011000" ($c -match '#define\s+USART1_BASE\s+0x40011000U')
Check "SPI1_BASE=0x40013000" ($c -match '#define\s+SPI1_BASE\s+0x40013000U')
Check "RCC_AHB1ENR 偏移 0x30" ($c -match '#define\s+RCC_AHB1ENR\s+\(\*\(volatile unsigned int \*\)\(RCC_BASE \+ 0x30U\)\)')
Check "RCC_APB2ENR 偏移 0x44" ($c -match '#define\s+RCC_APB2ENR\s+\(\*\(volatile unsigned int \*\)\(RCC_BASE \+ 0x44U\)\)')
Check "GPIOA_MODER/OSPEEDR/PUPDR/ODR/AFRL/AFRH 偏移" (
    ($c -match 'GPIOA_MODER\s+.*0x00U') -and ($c -match 'GPIOA_OSPEEDR\s+.*0x08U') -and
    ($c -match 'GPIOA_PUPDR\s+.*0x0CU') -and ($c -match 'GPIOA_ODR\s+.*0x14U') -and
    ($c -match 'GPIOA_AFRL\s+.*0x20U')  -and ($c -match 'GPIOA_AFRH\s+.*0x24U'))
Check "GPIOB_MODER/OSPEEDR/ODR 偏移" (
    ($c -match 'GPIOB_MODER\s+.*0x00U') -and ($c -match 'GPIOB_OSPEEDR\s+.*0x08U') -and
    ($c -match 'GPIOB_ODR\s+.*0x14U'))
Check "USART1 SR/DR/BRR/CR1 偏移" (
    ($c -match 'USART1_SR\s+.*0x00U') -and ($c -match 'USART1_DR\s+.*0x04U') -and
    ($c -match 'USART1_BRR\s+.*0x08U') -and ($c -match 'USART1_CR1\s+.*0x0CU'))
Check "SPI1 CR1=0x00 / SR=0x08 / DR=0x0C" (
    ($c -match 'SPI1_CR1\s+.*0x00U') -and ($c -match 'SPI1_SR\s+.*0x08U') -and
    ($c -match 'SPI1_DR\s+.*0x0CU'))
Check "SysTick 地址 0xE000E010/014/018" (
    ($c -match 'SYST_CSR\s+.*0xE000E010U') -and ($c -match 'SYST_RVR\s+.*0xE000E014U') -and
    ($c -match 'SYST_CVR\s+.*0xE000E018U'))

# --- 时钟使能位 ---
Check "AHB1ENR 使能 GPIOA(bit0)+GPIOB(bit1)" ($c -match 'RCC_AHB1ENR \|= \(1U << 0U\) \| \(1U << 1U\)')
Check "APB2ENR 使能 SPI1(bit12)+USART1(bit4)" ($c -match 'RCC_APB2ENR \|= \(1U << 12U\) \| \(1U << 4U\)')
Check "APB2ENR 没有误开 bit14(SYSCFG)" (-not ($c -match 'RCC_APB2ENR \|[^\n]*1U << 14U'))

# --- SPI1 ---
$spiCfg = [regex]::Match($c, 'SPI1_CR1 = \(1U << 9U\)[\s\S]*?;').Value
Check "SPI1_CR1: SSM(9)|SSI(8)|SPE(6)|MSTR(2)|CPOL(1)|CPHA(0)" (
    ($spiCfg -match '1U << 9U') -and ($spiCfg -match '1U << 8U') -and ($spiCfg -match '1U << 6U') -and
    ($spiCfg -match '1U << 2U') -and ($spiCfg -match '1U << 1U') -and ($spiCfg -match '1U << 0U'))
Check "SPI1_CR1 未误设 DFF(bit11)/LSBFIRST(bit7)" (-not ($spiCfg -match '1U << 11U') -and -not ($spiCfg -match '1U << 7U'))
$spiSend = [regex]::Match($c, 'static void spi_send[\s\S]*?\n\}').Value
Check "spi_send 检查 SPI1_SR 的 TXE(bit1) 与 BSY(bit7)" (
    ($spiSend -match 'SPI1_SR & \(1U << 1U\)') -and ($spiSend -match 'SPI1_SR & \(1U << 7U\)') -and
    -not ($spiSend -match 'SPI1_CR1'))
Check "SPI1 引脚 PA5/PA7 = AF5" (
    ($c -match 'gpio_set_af\(&GPIOA_MODER, &GPIOA_AFRL, 5U, 5U\)') -and
    ($c -match 'gpio_set_af\(&GPIOA_MODER, &GPIOA_AFRL, 7U, 5U\)'))
Check "PA5 未被配置成普通输出（不与 SCK 冲突）" (-not ($c -match 'gpio_set_out\(&GPIOA_MODER,\s*5U\)'))
Check "SPI 引脚已设高速 OSPEEDR" ($c -match 'gpio_set_speed_high\(&GPIOA_OSPEEDR, 5U\)' -and $c -match 'gpio_set_speed_high\(&GPIOA_OSPEEDR, 7U\)')

# --- USART1 ---
Check "USART1 PA9/PA10 = AF7" (
    ($c -match 'gpio_set_af\(&GPIOA_MODER, &GPIOA_AFRH, 9U, 7U\)') -and
    ($c -match 'gpio_set_af\(&GPIOA_MODER, &GPIOA_AFRH, 10U, 7U\)'))
$brr = [regex]::Match($c, 'USART1_BRR\s*=\s*0x([0-9A-Fa-f]+)U').Groups[1].Value
$brrVal = [Convert]::ToInt32($brr, 16)
$usartDiv = $brrVal / 16.0
$baud = 16000000.0 / (16.0 * $usartDiv)
$err = [Math]::Abs($baud - 115200.0) / 115200.0 * 100.0
Check "USART1 BRR=0x$brr 对应波特率误差 < 0.5%" ($err -lt 0.5) ("实际约 {0:N0} bps, 误差 {1:N3}%" -f $baud, $err)
Check "USART1 CR1 打开 UE(13)|TE(3)|RE(2)" ($c -match 'USART1_CR1 = \(1U << 13U\) \| \(1U << 3U\) \| \(1U << 2U\)')
Check "uart_send 等待 USART1_SR TXE(bit7)" ($c -match 'while \(!\(USART1_SR & \(1U << 7U\)\)\)')

# --- ST7789 ---
Check "ST7789 控制脚 CS=PB6 / RST=PB8 / DC=PB9" (
    ($c -match '#define ST7789_CS_PIN\s+6U') -and ($c -match '#define ST7789_RST_PIN\s+8U') -and
    ($c -match '#define ST7789_DC_PIN\s+9U'))
Check "控制脚配置为输出" (
    ($c -match 'gpio_set_out\(&GPIOB_MODER, ST7789_CS_PIN\)') -and
    ($c -match 'gpio_set_out\(&GPIOB_MODER, ST7789_RST_PIN\)') -and
    ($c -match 'gpio_set_out\(&GPIOB_MODER, ST7789_DC_PIN\)'))
$init = [regex]::Match($c, 'static void lcd_init[\s\S]*?\n\}').Value
$i11 = $init.IndexOf('0x11'); $i29 = $init.IndexOf('0x29'); $i36 = $init.IndexOf('0x36'); $i3A = $init.IndexOf('0x3A'); $i21 = $init.IndexOf('0x21')
Check "初始化含 SLPOUT/MADCTL/COLMOD/INVON/DISPON" (($i11 -ge 0) -and ($i29 -ge 0) -and ($i36 -ge 0) -and ($i3A -ge 0) -and ($i21 -ge 0))
Check "命令顺序 SLPOUT(0x11) 在 DISPON(0x29) 之前" ($i11 -lt $i29)
Check "SLPOUT 后延时 120ms，DISPON 后延时 20ms" (
    ($init -match 'lcd_cmd\(0x11\);[\s\S]*?delay_ms\(120\);') -and
    ($init -match 'lcd_cmd\(0x29\);[\s\S]*?delay_ms\(20\);'))
Check "COLMOD=0x55 (RGB565 16bit)" ($init -match 'lcd_cmd\(0x3A\);\s*lcd_data\(0x55\)')
Check "SysTick 1ms 重装值 = 16000-1" ($c -match 'SYST_RVR = \(HCLK_HZ / 1000U\) - 1U')
Check "HCLK_HZ=16000000" ($c -match '#define HCLK_HZ\s+16000000U')

# --- 字库 / 显示 ---
$fm = [regex]::Match($c, 'font_8x8\[\]\s*=\s*\{([\s\S]*?)\};')
$fcount = [regex]::Matches($fm.Groups[1].Value, '0x[0-9A-Fa-f]{2}').Count
Check "字库 64 字符 x 8 字节 = 512 字节" ($fcount -eq 512) ("实际 $fcount 字节")
Check "字库取模偏移 (c - 0x20) * 8" ($c -match 'font_8x8 \+ \(unsigned int\)\(c - 0x20U\) \* 8U')
Check "字模按【列】扫描: p[j]=第j列, bit(i)=第i行" (
    ($c -match 'b & \(1U << i\)') -and -not ($c -match '1U << \(7U - i\)'))
Check "字符窗口 8x8 与列扫描一致 (x..x+7 / y..y+7)" (
    $c -match 'lcd_set_window\(x, y, \(unsigned short\)\(x \+ 7U\), \(unsigned short\)\(y \+ 7U\)\)')
$pcBody = [regex]::Match($c, 'static void lcd_put_char[\s\S]*?\n\}').Value
Check "像素发射为【行优先】(外层 i=行, 内层 j=列) 防字符被转置" (
    ($pcBody -match 'for \(i = 0U?; i < 8U; i\+\+\)[\s\S]*?for \(j = 0U?; j < 8U; j\+\+\)') -and
    -not ($pcBody -match 'for \(j = 0U?; j < 8U; j\+\+\)[\s\S]*?for \(i = 0U?; i < 8U; i\+\+\)'))
Check "字符越界保护回退 '?'" ($c -match "if \(c < 0x20U \|\| c > 0x5FU\)")
Check "填充/字符绘制有屏幕边界检查" (($c -match 'x \+ w > 240U') -and ($c -match 'x \+ 8U > 240U'))

# --- 启动汇编 ---
$vec = [regex]::Match($s, 'g_pfnVectors:\n([\s\S]*?)\.size g_pfnVectors').Groups[1].Value
$vwords = [regex]::Matches($vec, '\.word\s+(\S+)')
Check "向量表共 98 项 (16 核心 + 82 IRQ)" ($vwords.Count -eq 98) ("实际 $($vwords.Count)")
Check "向量表第 0 项 = _estack" ($vwords[0].Groups[1].Value -eq '_estack')
Check "向量表第 1 项 = Reset_Handler" ($vwords[1].Groups[1].Value -eq 'Reset_Handler')
$vnames = $vwords | ForEach-Object { $_.Groups[1].Value }
$dups = $vnames | Where-Object { $_ -ne '0' } | Group-Object | Where-Object Count -gt 1
Check "向量表符号无重复" ($null -eq $dups)
Check "Reset_Handler 调用 main (bl main)" ($s -match 'bl\s+main')
Check "Reset_Handler 搬运 .data (_sidata->_sdata.._edata)" (
    ($s -match 'ldr r0, =_sdata') -and ($s -match 'ldr r1, =_edata') -and ($s -match 'ldr r2, =_sidata'))
Check "Reset_Handler 清零 .bss (_sbss.._ebss)" (($s -match 'ldr r0, =_sbss') -and ($s -match 'ldr r1, =_ebss'))
$weakNames = [regex]::Matches($s, 'def_weak\s+(\w+)') | ForEach-Object { $_.Groups[1].Value }
$handlerRefs = $vnames | Where-Object { $_ -match 'Handler$' } | Sort-Object -Unique
$missing = $handlerRefs | Where-Object { $_ -notin $weakNames -and $_ -ne 'Reset_Handler' }
Check "向量表引用的 Handler 都有弱定义" ($missing.Count -eq 0) ($(if ($missing) { "缺: $($missing -join ', ')" } else { "" }))

# --- 链接脚本 ---
foreach ($sym in @('_estack','_sidata','_sdata','_edata','_sbss','_ebss')) {
    Check "链接脚本定义符号 $sym" ($ld -match [regex]::Escape($sym))
}
Check "FLASH 1MB @0x08000000" ($ld -match 'FLASH\s+\(rx\)\s*:\s*ORIGIN = 0x08000000,\s*LENGTH = 1024K')
Check "RAM 128K @0x20000000" ($ld -match 'RAM\s+\(rwx\)\s*:\s*ORIGIN = 0x20000000,\s*LENGTH = 128K')
Check ".isr_vector 最先放置且 KEEP" ($ld.IndexOf('.isr_vector') -lt $ld.IndexOf('.text') -and ($ld -match 'KEEP\(\*\(\.isr_vector\)\)'))
Check ".data 的 LMA 在 FLASH (AT> FLASH)" ($ld -match '>RAM AT> FLASH')
Check "C 文件不再重复定义 Reset_Handler" (-not ($c -match 'void\s+Reset_Handler'))

if ($fail -eq 0) { Write-Host "`n全部检查通过 (0 失败)" -ForegroundColor Green; exit 0 }
else { Write-Host "`n失败 $fail 项" -ForegroundColor Red; exit 1 }