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
| `verify.ps1` | 静态自检脚本：59 项寄存器地址/位定义/向量表/链接符号/像素发射顺序检查，不用上板就能跑 |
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

Windows 上没有现成的，得先装工具链（任选一个）：

- 官方 **ARM GNU Toolchain**：`developer.arm.com/downloads/-/arm-gnu-toolchain-downloads`，下 `arm-gnu-toolchain-…-mingw-w64-i686-arm-none-eabi.exe`
- 或者 **xPack GNU Arm Embedded**：体积小一点

装完把 `<安装目录>\bin`（里面有 `arm-none-eabi-gcc.exe`）加进 PATH，开个新终端 `arm-none-eabi-gcc --version` 能出版本号就算成了。

然后：

```powershell
make            # 产出 firmware.elf / firmware.bin，中间会有两个 .o
make clean      # 连 .o 一起删掉
```

或者手动（注意分两步：C 和汇编用的旗标不一样，混在一起汇编器会抱怨）：

```powershell
# 1) 编译 C
arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -std=c11 -Os -g3 `
  -Wall -Wextra -Wconversion -Wshadow -Wpedantic -Werror `
  -ffreestanding -fno-common -fno-builtin -ffunction-sections -fdata-sections `
  -c bare_stm32f4_st7789.c -o bare_stm32f4_st7789.o

# 2) 编译汇编（不要带 -std / -Wconversion 那些）
arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft `
  -c startup_stm32f407.s -o startup_stm32f407.o

# 3) 链接
arm-none-eabi-gcc -mcpu=cortex-m4 -mthumb -mfloat-abi=soft `
  bare_stm32f4_st7789.o startup_stm32f407.o `
  -T stm32f407.ld -Wl,-Map=firmware.map -Wl,--gc-sections -nostdlib -o firmware.elf

# 4) 转 bin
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

1. **字库是"列优先"点阵，但发像素必须"行优先"**：字库里每个字节代表屏幕上的**一列**，`bit i` 是第 `i` 行。
   可 ST7789 的 RAMWR 是**一行一行从左到右**填的：第 k 个像素落在 行 = k/8、列 = k%8。
   所以发射时必须**外层走行、内层走列**（`for i(行) { for j(列) { p[j] 的 bit i } }`）。
   写成外层走列的话，字符会被整体转置——`H` 会变成横躺的"工"字形。这个坑很隐蔽：
   拿字库按"x=字节序号"画出来是正的，但那不等于屏幕上显示的样子。
2. **系统跑在复位默认 HSI 16MHz，没开 PLL**：所以 `USART1_BRR = 0x8B`（115200，误差 0.08%）、
   `SysTick 1ms = 16000 计数`、`SPI1 = PCLK/2 = 8MHz` 全是按 16MHz 算的。
   以后开 PLL 到 168MHz，这三处要同步改。
3. **SPI 用模式 3（CPOL=1, CPHA=1）+ 软件 NSS（SSM=1, SSI=1）**：SSI 必须置 1，否则 NSS 浮空会触发 MODF 把 SPI 关掉。
4. **别拿 Windows 的 gcc 直接编译运行**：文件里的 `0x40023800` 这类是 STM32 外设地址，
   在 PC 上访问非法地址会立刻崩（退出码 `3221225477` = 0xC0000005 访问违规）。这个是给板子跑固件的。
5. **全屏填充耗时**：240×240×2 = 115200 字节，SPI 8MHz 光传数据就要约 0.12 秒；
   但因为现在每发一个字节都会翻一次 CS（`lcd_data` 里），加上函数调用和 GPIO 开销，
   实际大约 **0.2~0.4 秒**。想更快就把 CS 拉低一次、连续写完整个窗口再拉高。
6. **C 和汇编的编译旗标不能混**：`-std=c11`、`-Wconversion`、`-Wshadow`、`-Wpedantic` 这些对
   `arm-none-eabi-as` 没意义，把 `.c` 和 `.s` 塞进同一条 gcc 命令、共用一套 CFLAGS 时，
   汇编器会刷一排 "option … is valid for C/ObjC but not for assembler" 的警告。
   Makefile 里已经拆成 `CFLAGS`（带 `-Werror`）和 `ASFLAGS`（只留 `-mcpu/-mthumb/-mfloat-abi`），
   `.c`、`.s` 各自编成 `.o` 再链接。

## 上板后颜色不对怎么办

不同批次的 ST7789 模组，这两个设置可能不一样，文件开头有两个宏专门留给你改：

| 现象 | 改哪个 | 怎么改 |
|------|--------|--------|
| 红蓝互换（本该红的显示成蓝） | `ST7789_MADCTL` | `0x00` 改成 `0x08` |
| 底色发白、黑白反了 | `ST7789_INVERSION` | `1` 改成 `0`（用 INVOFF 0x20 代替 INVON 0x21） |

改完重新 `make` 烧进去就行，只动这两行，别的地方不用碰。

## 许可

MIT，见 `LICENSE`。随便改、随便用、可以商用，保留版权声明即可。
