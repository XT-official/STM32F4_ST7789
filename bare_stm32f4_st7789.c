
// 硬件假设：
//   ST7789 : SCK=PA5, MOSI=PA7 (SPI1 AF5), CS=PB6, RST=PB8, DC=PB9
//   USART1 : TX=PA9, RX=PA10 (AF7), 115200 8N1
//   系统时钟：复位默认 HSI 16MHz（与 BRR / SysTick 计算一致）
//
// 启动代码在 startup_stm32f407.s，链接脚本 stm32f407.ld

#define RCC_BASE     0x40023800U
#define GPIOA_BASE   0x40020000U
#define GPIOB_BASE   0x40020400U
#define USART1_BASE  0x40011000U
#define SPI1_BASE    0x40013000U

#define RCC_AHB1ENR  (*(volatile unsigned int *)(RCC_BASE + 0x30U))
#define RCC_APB2ENR  (*(volatile unsigned int *)(RCC_BASE + 0x44U))

#define GPIOA_MODER   (*(volatile unsigned int *)(GPIOA_BASE + 0x00U))
#define GPIOA_OSPEEDR (*(volatile unsigned int *)(GPIOA_BASE + 0x08U))
#define GPIOA_PUPDR   (*(volatile unsigned int *)(GPIOA_BASE + 0x0CU))
#define GPIOA_ODR     (*(volatile unsigned int *)(GPIOA_BASE + 0x14U))
#define GPIOA_AFRL    (*(volatile unsigned int *)(GPIOA_BASE + 0x20U))
#define GPIOA_AFRH    (*(volatile unsigned int *)(GPIOA_BASE + 0x24U))

#define GPIOB_MODER   (*(volatile unsigned int *)(GPIOB_BASE + 0x00U))
#define GPIOB_OSPEEDR (*(volatile unsigned int *)(GPIOB_BASE + 0x08U))
#define GPIOB_ODR     (*(volatile unsigned int *)(GPIOB_BASE + 0x14U))

#define USART1_SR    (*(volatile unsigned int *)(USART1_BASE + 0x00U))
#define USART1_DR    (*(volatile unsigned int *)(USART1_BASE + 0x04U))
#define USART1_BRR   (*(volatile unsigned int *)(USART1_BASE + 0x08U))
#define USART1_CR1   (*(volatile unsigned int *)(USART1_BASE + 0x0CU))

#define SPI1_CR1     (*(volatile unsigned int *)(SPI1_BASE + 0x00U))
#define SPI1_SR      (*(volatile unsigned int *)(SPI1_BASE + 0x08U))
#define SPI1_DR      (*(volatile unsigned int *)(SPI1_BASE + 0x0CU))

/* Cortex-M4 SysTick 寄存器 */
#define SYST_CSR     (*(volatile unsigned int *)0xE000E010U)
#define SYST_RVR     (*(volatile unsigned int *)0xE000E014U)
#define SYST_CVR     (*(volatile unsigned int *)0xE000E018U)

#define ST7789_RST_PIN  8U
#define ST7789_DC_PIN   9U
#define ST7789_CS_PIN   6U

/* 不同批次/不同厂家的 ST7789 模组，这两项可能不一样，上板后按现象改：
   1) 颜色红蓝互换  -> ST7789_MADCTL 改成 0x08（BGR）
   2) 黑白反了(底色发白) -> ST7789_INVERSION 改成 0（用 INVOFF 0x20）
   默认：RGB 顺序 + 开启反相，覆盖市面上大多数 240x240 IPS 模组。 */
#define ST7789_MADCTL     0x00U
#define ST7789_INVERSION  1

#define HCLK_HZ         16000000U      /* 复位默认 HSI 16MHz */

/* ASCII 0x20 ~ 0x5F (空格 ~ 下划线)，共 64 个字符 × 8 字节 */
static const unsigned char font_8x8[] = {
    0x00,0x00,0x00,0x00,0x00,0x00,0x00,0x00,
    0x00,0x00,0x5F,0x00,0x00,0x00,0x00,0x00,
    0x00,0x07,0x00,0x07,0x00,0x00,0x00,0x00,
    0x14,0x7F,0x14,0x7F,0x14,0x00,0x00,0x00,
    0x24,0x2A,0x7F,0x2A,0x12,0x00,0x00,0x00,
    0x23,0x13,0x08,0x64,0x62,0x00,0x00,0x00,
    0x36,0x49,0x55,0x22,0x50,0x00,0x00,0x00,
    0x00,0x05,0x03,0x00,0x00,0x00,0x00,0x00,
    0x00,0x1C,0x22,0x41,0x00,0x00,0x00,0x00,
    0x00,0x41,0x22,0x1C,0x00,0x00,0x00,0x00,
    0x08,0x2A,0x1C,0x2A,0x08,0x00,0x00,0x00,
    0x08,0x08,0x3E,0x08,0x08,0x00,0x00,0x00,
    0x00,0x50,0x30,0x00,0x00,0x00,0x00,0x00,
    0x08,0x08,0x08,0x08,0x08,0x00,0x00,0x00,
    0x00,0x60,0x60,0x00,0x00,0x00,0x00,0x00,
    0x20,0x10,0x08,0x04,0x02,0x00,0x00,0x00,
    0x3E,0x51,0x49,0x45,0x3E,0x00,0x00,0x00,
    0x00,0x42,0x7F,0x40,0x00,0x00,0x00,0x00,
    0x42,0x61,0x51,0x49,0x46,0x00,0x00,0x00,
    0x21,0x41,0x45,0x4B,0x31,0x00,0x00,0x00,
    0x18,0x14,0x12,0x7F,0x10,0x00,0x00,0x00,
    0x27,0x45,0x45,0x45,0x39,0x00,0x00,0x00,
    0x3C,0x4A,0x49,0x49,0x30,0x00,0x00,0x00,
    0x01,0x71,0x09,0x05,0x03,0x00,0x00,0x00,
    0x36,0x49,0x49,0x49,0x36,0x00,0x00,0x00,
    0x06,0x49,0x49,0x29,0x1E,0x00,0x00,0x00,
    0x00,0x36,0x36,0x00,0x00,0x00,0x00,0x00,
    0x00,0x56,0x36,0x00,0x00,0x00,0x00,0x00,
    0x08,0x14,0x22,0x41,0x00,0x00,0x00,0x00,
    0x14,0x14,0x14,0x14,0x14,0x00,0x00,0x00,
    0x41,0x22,0x14,0x08,0x00,0x00,0x00,0x00,
    0x02,0x01,0x51,0x09,0x06,0x00,0x00,0x00,
    0x32,0x49,0x79,0x41,0x3E,0x00,0x00,0x00,
    0x7E,0x11,0x11,0x11,0x7E,0x00,0x00,0x00,
    0x7F,0x49,0x49,0x49,0x36,0x00,0x00,0x00,
    0x3E,0x41,0x41,0x41,0x22,0x00,0x00,0x00,
    0x7F,0x41,0x41,0x22,0x1C,0x00,0x00,0x00,
    0x7F,0x49,0x49,0x49,0x41,0x00,0x00,0x00,
    0x7F,0x09,0x09,0x09,0x01,0x00,0x00,0x00,
    0x3E,0x41,0x49,0x49,0x7A,0x00,0x00,0x00,
    0x7F,0x08,0x08,0x08,0x7F,0x00,0x00,0x00,
    0x00,0x41,0x7F,0x41,0x00,0x00,0x00,0x00,
    0x20,0x40,0x41,0x3F,0x01,0x00,0x00,0x00,
    0x7F,0x08,0x14,0x22,0x41,0x00,0x00,0x00,
    0x7F,0x40,0x40,0x40,0x40,0x00,0x00,0x00,
    0x7F,0x02,0x0C,0x02,0x7F,0x00,0x00,0x00,
    0x7F,0x04,0x08,0x10,0x7F,0x00,0x00,0x00,
    0x3E,0x41,0x41,0x41,0x3E,0x00,0x00,0x00,
    0x7F,0x09,0x09,0x09,0x06,0x00,0x00,0x00,
    0x3E,0x41,0x51,0x21,0x5E,0x00,0x00,0x00,
    0x7F,0x09,0x19,0x29,0x46,0x00,0x00,0x00,
    0x26,0x49,0x49,0x49,0x32,0x00,0x00,0x00,
    0x01,0x01,0x7F,0x01,0x01,0x00,0x00,0x00,
    0x3F,0x40,0x40,0x40,0x3F,0x00,0x00,0x00,
    0x1F,0x20,0x40,0x20,0x1F,0x00,0x00,0x00,
    0x3F,0x40,0x38,0x40,0x3F,0x00,0x00,0x00,
    0x63,0x14,0x08,0x14,0x63,0x00,0x00,0x00,
    0x07,0x08,0x70,0x08,0x07,0x00,0x00,0x00,
    0x61,0x51,0x49,0x45,0x43,0x00,0x00,0x00,
    0x00,0x7F,0x41,0x41,0x00,0x00,0x00,0x00,
    0x02,0x04,0x08,0x10,0x20,0x00,0x00,0x00,
    0x00,0x41,0x41,0x7F,0x00,0x00,0x00,0x00,
    0x04,0x02,0x01,0x02,0x04,0x00,0x00,0x00,
    0x40,0x40,0x40,0x40,0x40,0x00,0x00,0x00,
};
_Static_assert(sizeof(font_8x8) == 64U * 8U, "font_8x8 must be 64 chars x 8 bytes");

/* ---------- 基于 SysTick 的毫秒级延时（HCLK = 16MHz） ---------- */
static void delay_ms(unsigned int ms)
{
    while (ms--) {
        SYST_CSR = 0U;                        /* 先停计数器：RVR 要在停的时候改才最稳 */
        SYST_RVR = (HCLK_HZ / 1000U) - 1U;    /* 16000 - 1 = 1ms */
        SYST_CVR = 0U;                        /* 写 CVR 会同时清掉 COUNTFLAG */
        SYST_CSR = 0x05U;                     /* ENABLE | CLKSOURCE(HCLK) */
        while (!(SYST_CSR & (1U << 16)))      /* 等 COUNTFLAG 置位 */
            ;
    }
    SYST_CSR = 0U;
}

static void gpio_set_out(volatile unsigned int *moder, unsigned int pin)
{
    *moder &= ~(3U << (pin * 2U));
    *moder |=  (1U << (pin * 2U));
}

static void gpio_set_af(volatile unsigned int *moder, volatile unsigned int *afr,
                        unsigned int pin, unsigned int af)
{
    *moder &= ~(3U << (pin * 2U));
    *moder |=  (2U << (pin * 2U));             /* 复用功能 */
    if (pin < 8U) {
        *afr &= ~(0xFU << (pin * 4U));
        *afr |=  (af << (pin * 4U));
    } else {
        unsigned int p = pin - 8U;
        *afr &= ~(0xFU << (p * 4U));
        *afr |=  (af << (p * 4U));
    }
}

static void gpio_set_speed_high(volatile unsigned int *ospeedr, unsigned int pin)
{
    *ospeedr &= ~(3U << (pin * 2U));
    *ospeedr |=  (2U << (pin * 2U));           /* 高速档 */
}

static void gpio_high(volatile unsigned int *odr, unsigned int pin)
{
    *odr |= (1U << pin);
}

static void gpio_low(volatile unsigned int *odr, unsigned int pin)
{
    *odr &= ~(1U << pin);
}

static void spi_send(unsigned char b)
{
    while (!(SPI1_SR & (1U << 1U)))            /* 等 TXE */
        ;
    SPI1_DR = b;
    while (!(SPI1_SR & (1U << 1U)))            /* 等 TXE，数据进入移位寄存器 */
        ;
    while (SPI1_SR & (1U << 7U))               /* 等 BSY 清零，移位完成 */
        ;
}

static void lcd_cmd(unsigned char cmd)
{
    gpio_low(&GPIOB_ODR, ST7789_DC_PIN);
    gpio_low(&GPIOB_ODR, ST7789_CS_PIN);
    spi_send(cmd);
    gpio_high(&GPIOB_ODR, ST7789_CS_PIN);
}

static void lcd_data(unsigned char dat)
{
    gpio_high(&GPIOB_ODR, ST7789_DC_PIN);
    gpio_low(&GPIOB_ODR, ST7789_CS_PIN);
    spi_send(dat);
    gpio_high(&GPIOB_ODR, ST7789_CS_PIN);
}

static void lcd_reset(void)
{
    gpio_low(&GPIOB_ODR, ST7789_RST_PIN);
    delay_ms(10);
    gpio_high(&GPIOB_ODR, ST7789_RST_PIN);
    delay_ms(120);
}

static void lcd_init(void)
{
    lcd_reset();

    lcd_cmd(0x11);                              /* SLPOUT */
    delay_ms(120);

    lcd_cmd(0x36); lcd_data((unsigned char)ST7789_MADCTL);   /* MADCTL: 行/列扫描方向 + RGB/BGR */
    lcd_cmd(0x3A); lcd_data(0x55);              /* COLMOD: RGB565 */

    lcd_cmd(0xB2);                              /* PORCTRL */
    lcd_data(0x0C); lcd_data(0x0C); lcd_data(0x00);
    lcd_data(0x33); lcd_data(0x33);
    lcd_cmd(0xB7); lcd_data(0x35);              /* GCTRL */
    lcd_cmd(0xBB); lcd_data(0x1F);              /* VCTRL */
    lcd_cmd(0xC0); lcd_data(0x2C);              /* LCMCTRL */
    lcd_cmd(0xC2); lcd_data(0x01);              /* VDVVRHEN */
    lcd_cmd(0xC3); lcd_data(0x12);              /* VRHS */
    lcd_cmd(0xC4); lcd_data(0x20);              /* VDVS */
    lcd_cmd(0xC6); lcd_data(0x0F);              /* FRCTRL2 */
    lcd_cmd(0xD0); lcd_data(0xA4); lcd_data(0xA1); /* PWCTRL1 */

    lcd_cmd(0xE0);                              /* PVGAMCTRL */
    lcd_data(0xD0); lcd_data(0x08); lcd_data(0x11); lcd_data(0x08);
    lcd_data(0x0C); lcd_data(0x15); lcd_data(0x39); lcd_data(0x44);
    lcd_data(0x51); lcd_data(0x0B); lcd_data(0x13); lcd_data(0x14);
    lcd_data(0x28); lcd_data(0x2F);

    lcd_cmd(0xE1);                              /* NVGAMCTRL */
    lcd_data(0xD0); lcd_data(0x08); lcd_data(0x10); lcd_data(0x08);
    lcd_data(0x06); lcd_data(0x06); lcd_data(0x39); lcd_data(0x44);
    lcd_data(0x50); lcd_data(0x0E); lcd_data(0x13); lcd_data(0x11);
    lcd_data(0x28); lcd_data(0x2F);

    lcd_cmd((unsigned char)(ST7789_INVERSION ? 0x21 : 0x20));  /* INVON 0x21 / INVOFF 0x20 */
    lcd_cmd(0x29);                              /* DISPON */
    delay_ms(20);                               /* 显示打开后等 20ms 再写显存 */
}

static void lcd_set_window(unsigned short x1, unsigned short y1,
                           unsigned short x2, unsigned short y2)
{
    lcd_cmd(0x2A);
    lcd_data((unsigned char)((x1 >> 8) & 0xFF)); lcd_data((unsigned char)(x1 & 0xFF));
    lcd_data((unsigned char)((x2 >> 8) & 0xFF)); lcd_data((unsigned char)(x2 & 0xFF));

    lcd_cmd(0x2B);
    lcd_data((unsigned char)((y1 >> 8) & 0xFF)); lcd_data((unsigned char)(y1 & 0xFF));
    lcd_data((unsigned char)((y2 >> 8) & 0xFF)); lcd_data((unsigned char)(y2 & 0xFF));

    lcd_cmd(0x2C);
}

static void lcd_fill(unsigned short x, unsigned short y,
                     unsigned short w, unsigned short h,
                     unsigned short color)
{
    unsigned short i, j;
    if (w == 0U || h == 0U) {
        return;
    }
    if ((unsigned int)x + w > 240U || (unsigned int)y + h > 240U) {
        return;
    }
    lcd_set_window(x, y, (unsigned short)(x + w - 1U), (unsigned short)(y + h - 1U));
    for (j = 0; j < h; j++) {
        for (i = 0; i < w; i++) {
            lcd_data((unsigned char)(color >> 8));
            lcd_data((unsigned char)(color & 0xFF));
        }
    }
}

static void lcd_put_char(unsigned short x, unsigned short y, unsigned char ch,
                         unsigned short fg, unsigned short bg)
{
    unsigned int i, j;
    const unsigned char *p;
    unsigned char c = ch;

    if (c >= (unsigned char)'a' && c <= (unsigned char)'z') {
        c = (unsigned char)(c - 32U);          /* 字库只有大写 */
    }
    if (c < 0x20U || c > 0x5FU) {
        c = (unsigned char)'?';
    }
    if ((unsigned int)x + 8U > 240U || (unsigned int)y + 8U > 240U) {
        return;
    }
    p = font_8x8 + (unsigned int)(c - 0x20U) * 8U;

    /* 本字库是「列优先」点阵：每个字节 = 屏幕上的一列（p[j] 是第 j 列），bit i = 第 i 行。
       但 ST7789 的 RAMWR 是「按行、一行从左到右」逐点填的：
       第 k 个像素落在 行 = k/宽、列 = k%宽。
       所以必须外层走「行」、内层走「列」，让第 k 个像素的 k = i*8 + j 对上 (行 i, 列 j)。
       写成外层走列、内层走行的话，字符会被整体转置（H 变成横躺的工字形）。 */
    lcd_set_window(x, y, (unsigned short)(x + 7U), (unsigned short)(y + 7U));
    for (i = 0; i < 8U; i++) {                 /* i：第 i 行（字库里是 bit 序号） */
        for (j = 0; j < 8U; j++) {             /* j：第 j 列（字库里是一个字节） */
            unsigned char b = p[j];
            unsigned short c16 = (b & (1U << i)) ? fg : bg;
            lcd_data((unsigned char)(c16 >> 8));
            lcd_data((unsigned char)(c16 & 0xFF));
        }
    }
}

static void uart_send(unsigned char c)
{
    while (!(USART1_SR & (1U << 7U)))          /* 等 TXE */
        ;
    USART1_DR = c;
}

static void uart_puts(const char *s)
{
    while (*s != '\0') {
        uart_send((unsigned char)*s++);
    }
}

static void clock_init(void)
{
    RCC_AHB1ENR |= (1U << 0U) | (1U << 1U);    /* GPIOA, GPIOB */
    RCC_APB2ENR |= (1U << 12U) | (1U << 4U);   /* SPI1, USART1 */

    /* RM0090：置位时钟使能后要过 2 个 APB 周期，对应外设的寄存器才真正可写。
       只读一次 RCC 寄存器其实不算屏障，这里连读两次，把这段时间留出来
       （寄存器是 volatile，读操作不会被编译器优化掉）。 */
    (void)RCC_AHB1ENR;
    (void)RCC_APB2ENR;
}

static void gpio_init(void)
{
    /* PA5=SPI1_SCK, PA7=SPI1_MOSI -> AF5 */
    gpio_set_af(&GPIOA_MODER, &GPIOA_AFRL, 5U, 5U);
    gpio_set_af(&GPIOA_MODER, &GPIOA_AFRL, 7U, 5U);
    gpio_set_speed_high(&GPIOA_OSPEEDR, 5U);
    gpio_set_speed_high(&GPIOA_OSPEEDR, 7U);

    /* PA9=USART1_TX, PA10=USART1_RX -> AF7 */
    gpio_set_af(&GPIOA_MODER, &GPIOA_AFRH, 9U, 7U);
    gpio_set_af(&GPIOA_MODER, &GPIOA_AFRH, 10U, 7U);
    /* PA10 上拉，避免 RX 悬空 */
    GPIOA_PUPDR &= ~(3U << (10U * 2U));
    GPIOA_PUPDR |=  (1U << (10U * 2U));

    /* PB6=CS, PB8=RST, PB9=DC -> 推挽输出 */
    gpio_set_out(&GPIOB_MODER, ST7789_CS_PIN);
    gpio_set_out(&GPIOB_MODER, ST7789_RST_PIN);
    gpio_set_out(&GPIOB_MODER, ST7789_DC_PIN);
    gpio_set_speed_high(&GPIOB_OSPEEDR, ST7789_CS_PIN);
    gpio_set_speed_high(&GPIOB_OSPEEDR, ST7789_RST_PIN);
    gpio_set_speed_high(&GPIOB_OSPEEDR, ST7789_DC_PIN);

    gpio_high(&GPIOB_ODR, ST7789_CS_PIN);
    gpio_high(&GPIOB_ODR, ST7789_RST_PIN);
}

static void spi_init(void)
{
    /* 先关 SPE 再配置；SSM=1, SSI=1 防 NSS 浮空触发 MODF
       MSTR=1，BR=000(fPCLK/2=8MHz)，CPOL=1, CPHA=1 -> 模式 3 */
    SPI1_CR1 = 0U;                             /* 先关 SPE，配置期间不启动传输 */
    SPI1_CR1 = (1U << 9U) | (1U << 8U) | (1U << 6U) |
               (1U << 2U) | (1U << 1U) | (1U << 0U);
                                               /* SSM|SSI|SPE|MSTR|CPOL|CPHA */
}

static void uart_init(void)
{
    /* HSI 16MHz，APB2=16MHz，115200 8N1: 16e6/(16*115200)=8.6806 -> BRR=0x8B */
    USART1_BRR = 0x008BU;
    USART1_CR1 = (1U << 13U) | (1U << 3U) | (1U << 2U);   /* UE | TE | RE */
}

int main(void)
{
    clock_init();
    gpio_init();
    spi_init();
    uart_init();

    lcd_init();
    lcd_fill(0U, 0U, 240U, 240U, 0x0000U);
    lcd_put_char(10U, 10U, (unsigned char)'H', 0xFFFFU, 0x0000U);
    lcd_put_char(18U, 10U, (unsigned char)'i', 0xFFFFU, 0x0000U);
    uart_puts("Bare metal STM32 + ST7789 ready.\n");

    while (1) {
        __asm__ volatile("nop");
    }
    /* 不会到达 */
}
