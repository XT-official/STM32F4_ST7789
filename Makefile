# Makefile - bare_stm32f4_st7789 + STM32F407
CC      = arm-none-eabi-gcc
OBJCOPY = arm-none-eabi-objcopy
SIZE    = arm-none-eabi-size

# 只给 C 用的旗标放在 CFLAGS 里，不要混进汇编那一路：
# -std=c11 / -Wconversion / -Wshadow / -Wpedantic 这些对汇编器无意义，
# 混在一起会让 assembler 报 "option ... is valid for C but not for assembler"。
CFLAGS  = -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -std=c11 -Os -g3 \
          -Wall -Wextra -Wconversion -Wshadow -Wpedantic -Werror \
          -ffreestanding -fno-common -fno-builtin \
          -ffunction-sections -fdata-sections

# 汇编器只认这些
ASFLAGS = -mcpu=cortex-m4 -mthumb -mfloat-abi=soft

# 链接期旗标（-nostdlib 是链接选项，不属于 CFLAGS）
LDFLAGS = -T stm32f407.ld -Wl,-Map=firmware.map -Wl,--gc-sections -nostdlib

OBJS = bare_stm32f4_st7789.o startup_stm32f407.o

all: firmware.elf firmware.bin

%.o: %.c
	$(CC) $(CFLAGS) -c $< -o $@

%.o: %.s
	$(CC) $(ASFLAGS) -c $< -o $@

firmware.elf: $(OBJS) stm32f407.ld
	$(CC) $(ASFLAGS) $(OBJS) $(LDFLAGS) -o $@
	$(SIZE) $@

firmware.bin: firmware.elf
	$(OBJCOPY) -O binary $< $@

clean:
	-$(RM) firmware.elf firmware.bin firmware.map $(OBJS)

.PHONY: all clean
