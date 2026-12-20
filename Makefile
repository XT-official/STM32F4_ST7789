# Makefile - bare_stm32f4_st7789 + STM32F407
CC      = arm-none-eabi-gcc
OBJCOPY = arm-none-eabi-objcopy
SIZE    = arm-none-eabi-size

CFLAGS = -mcpu=cortex-m4 -mthumb -mfloat-abi=soft -std=c11 -Os -g3 \
         -Wall -Wextra -Wconversion -Wshadow -Wpedantic \
         -ffreestanding -fno-common -fno-builtin -nostdlib \
         -ffunction-sections -fdata-sections
LDFLAGS = -T stm32f407.ld -Wl,-Map=firmware.map -Wl,--gc-sections -nostdlib

SRCS = bare_stm32f4_st7789.c startup_stm32f407.s

all: firmware.elf firmware.bin

firmware.elf: $(SRCS) stm32f407.ld
	$(CC) $(CFLAGS) $(SRCS) $(LDFLAGS) -o $@
	$(SIZE) $@

firmware.bin: firmware.elf
	$(OBJCOPY) -O binary $< $@

clean:
	-$(RM) firmware.elf firmware.bin firmware.map

.PHONY: all clean
