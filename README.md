# STM32F407 + ST7789 裸机 Hello

一个**零依赖、纯寄存器级**的 STM32F407 裸机小程序：不碰 HAL、不碰标准库，直接配时钟/GPIO/SPI1/USART1，
在 240×240 的 ST7789 屏上画出 `HI`，同时从串口打印一行字。

适合拿来当"第一个能看见画面的裸机工程"模板，或者对照着学：向量表 → 链接脚本 → 外设寄存器。

## 文件

| 文件 | 作用 |
|------|------|
| `bare_stm32f4_st7789.c` | 主程序：时钟/GPIO/SPI1/USART1 初始化，ST7789 驱动，显示 `HI`，串口输出 |
| `startup_stm32f407.s` | 启动汇编：中断向量表（16 系统项 + 82 个 IRQ）+ Reset_Handler（搬 .data、清 .bss、跳 main） |
| `stm32f407.ld` | 链接脚本：FLASH 1MB / RAM 128KB / CCM 64KB，栈顶 `_estack = 0x20020000` |
| `Makefile` | 编译脚本（`arm-none-eabi-gcc`） |
| `verify.ps1` | 静态自检脚本：50+ 项寄存器地址/位定义/向量表/链接符号检查，不用上板就能跑 |
| `LICENSE` | MIT |

## 接线

| ST7789 | STM32F407 |
|--------|-----------|
| SCL/SCK | PA5 |
| SDA/MOSI | PA7 |
| CS | PB6 |
| RST | PB8 |
| DC | PB9 |
| VCC / GND | 3.3V / GND（模块若有 BLK 背光引脚请接 3.3V） |

USART1：PA9(TX) → USB-TTL 的 RX，PA10(RX) ← USB-TTL 的 TX，GND 共地，115200 8N1。

## 编译（需要 arm-none-eabi-gcc）

```powershell
make            # 产出 firmware.elf / firmware.bin
make clean
```

或者手动：

```powershell
arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -std=c11 -Os -g3 -Wall -Wextra `
  -ffreestanding -fno-common -fno-builtin -nostdlib -ffunction-sections -fdata-sections `
  bare_stm32f4_st7789.c startup_stm32f407.s -T stm32f407.ld `
  -Wl,-Map=firmware.map -Wl,--gc-sections -nostdlib -o firmware.elf
arm-none-eabi-objcopy -O binary firmware.elf firmware.bin
```

把 `firmware.bin` 烧录到 `0x08000000`（ST-Link / DAP-Link / 串口 ISP 均可）。

## 自检（不用板子）

```powershell
powershell -ExecutionPolicy Bypass -File .\verify.ps1
```

会检查：寄存器基址与偏移、时钟使能位、SPI 控制位、波特率误差、字库长度与扫描方向、向量表项数与符号、链接脚本符号是否配齐。

## 预期现象

- ST7789 先整屏填黑，然后左上角显示白色 `HI`（字库只有大写，`i` 自动转 `I`）。
- 串口输出：`Bare metal STM32 + ST7789 ready.`

## 几个关键点（踩过的坑）

1. **字库是"列优先"点阵**：每个字节代表屏幕上的一列，`bit0` 是最上面一行；而 LCD 窗口数据是按行从左到右扫的。
   所以绘制必须外层走列、内层走行（`p[j]` 配 `1U << i`）。写成按行读表的话，字符会整体转置成乱码。
2. **系统跑在复位默认 HSI 16MHz，没开 PLL**：所以 `USART1_BRR = 0x8B`（115200，误差 0.08%）、
   `SysTick 1ms = 16000 计数`、`SPI1 = PCLK/2 = 8MHz` 全是按 16MHz 算的。
   以后开 PLL 到 168MHz，这三处要同步改。
3. **SPI 用模式 3（CPOL=1, CPHA=1）+ 软件 NSS（SSM=1, SSI=1）**：SSI 必须置 1，否则 NSS 浮空会触发 MODF 把 SPI 关掉。
4. **别拿 Windows 的 gcc 直接编译运行**：文件里的 `0x40023800` 这类是 STM32 外设地址，
   在 PC 上访问非法地址会立刻崩（退出码 `3221225477` = 0xC0000005 访问违规）。这个是给板子跑固件的。
5. **全屏填充耗时**：240×240×2 字节约 115KB，SPI 8MHz 下大约 0.12 秒。

## 许可

MIT，见 `LICENSE`。随便改、随便用、可以商用，保留版权声明即可。
