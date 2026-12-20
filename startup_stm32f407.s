/* startup_stm32f407.s - STM32F407 最小启动汇编 (GNU as / arm-none-eabi-gcc) */
    .syntax unified
    .cpu cortex-m4
    .fpu softvfp
    .thumb

    .global g_pfnVectors
    .global Reset_Handler

/* ---------------- 中断向量表 (放在 0x08000000，由链接脚本 .isr_vector 指定) ---------------- */
    .section .isr_vector,"a",%progbits
    .type g_pfnVectors, %object
g_pfnVectors:
    .word _estack                 /* 初始 MSP */
    .word Reset_Handler
    .word NMI_Handler
    .word HardFault_Handler
    .word MemManage_Handler
    .word BusFault_Handler
    .word UsageFault_Handler
    .word 0
    .word 0
    .word 0
    .word 0
    .word SVC_Handler
    .word DebugMon_Handler
    .word 0
    .word PendSV_Handler
    .word SysTick_Handler

    /* 外部中断 IRQ 0 ~ 81 */
    .word WWDG_IRQHandler
    .word PVD_IRQHandler
    .word TAMP_STAMP_IRQHandler
    .word RTC_WKUP_IRQHandler
    .word FLASH_IRQHandler
    .word RCC_IRQHandler
    .word EXTI0_IRQHandler
    .word EXTI1_IRQHandler
    .word EXTI2_IRQHandler
    .word EXTI3_IRQHandler
    .word EXTI4_IRQHandler
    .word DMA1_Stream0_IRQHandler
    .word DMA1_Stream1_IRQHandler
    .word DMA1_Stream2_IRQHandler
    .word DMA1_Stream3_IRQHandler
    .word DMA1_Stream4_IRQHandler
    .word DMA1_Stream5_IRQHandler
    .word DMA1_Stream6_IRQHandler
    .word ADC_IRQHandler
    .word CAN1_TX_IRQHandler
    .word CAN1_RX0_IRQHandler
    .word CAN1_RX1_IRQHandler
    .word CAN1_SCE_IRQHandler
    .word EXTI9_5_IRQHandler
    .word TIM1_BRK_TIM9_IRQHandler
    .word TIM1_UP_TIM10_IRQHandler
    .word TIM1_TRG_COM_TIM11_IRQHandler
    .word TIM1_CC_IRQHandler
    .word TIM2_IRQHandler
    .word TIM3_IRQHandler
    .word TIM4_IRQHandler
    .word I2C1_EV_IRQHandler
    .word I2C1_ER_IRQHandler
    .word I2C2_EV_IRQHandler
    .word I2C2_ER_IRQHandler
    .word SPI1_IRQHandler
    .word SPI2_IRQHandler
    .word USART1_IRQHandler
    .word USART2_IRQHandler
    .word USART3_IRQHandler
    .word EXTI15_10_IRQHandler
    .word RTC_Alarm_IRQHandler
    .word OTG_FS_WKUP_IRQHandler
    .word TIM8_BRK_TIM12_IRQHandler
    .word TIM8_UP_TIM13_IRQHandler
    .word TIM8_TRG_COM_TIM14_IRQHandler
    .word TIM8_CC_IRQHandler
    .word DMA1_Stream7_IRQHandler
    .word FSMC_IRQHandler
    .word SDIO_IRQHandler
    .word TIM5_IRQHandler
    .word SPI3_IRQHandler
    .word UART4_IRQHandler
    .word UART5_IRQHandler
    .word TIM6_DAC_IRQHandler
    .word TIM7_IRQHandler
    .word DMA2_Stream0_IRQHandler
    .word DMA2_Stream1_IRQHandler
    .word DMA2_Stream2_IRQHandler
    .word DMA2_Stream3_IRQHandler
    .word DMA2_Stream4_IRQHandler
    .word ETH_IRQHandler
    .word ETH_WKUP_IRQHandler
    .word CAN2_TX_IRQHandler
    .word CAN2_RX0_IRQHandler
    .word CAN2_RX1_IRQHandler
    .word CAN2_SCE_IRQHandler
    .word OTG_FS_IRQHandler
    .word DMA2_Stream5_IRQHandler
    .word DMA2_Stream6_IRQHandler
    .word DMA2_Stream7_IRQHandler
    .word USART6_IRQHandler
    .word I2C3_EV_IRQHandler
    .word I2C3_ER_IRQHandler
    .word OTG_HS_EP1_OUT_IRQHandler
    .word OTG_HS_EP1_IN_IRQHandler
    .word OTG_HS_WKUP_IRQHandler
    .word OTG_HS_IRQHandler
    .word DCMI_IRQHandler
    .word CRYP_IRQHandler
    .word HASH_RNG_IRQHandler
    .word FPU_IRQHandler
    .size g_pfnVectors, . - g_pfnVectors

/* ---------------- Reset_Handler：搬运 .data，清 .bss，跳 main ---------------- */
    .section .text.Reset_Handler,"ax",%progbits
    .weak Reset_Handler
    .type Reset_Handler, %function
Reset_Handler:
    ldr r0, =_estack
    msr msp, r0

    /* copy .data from FLASH (_sidata) to RAM (_sdata.._edata) */
    ldr r0, =_sdata
    ldr r1, =_edata
    ldr r2, =_sidata
copy_data_loop:
    cmp r0, r1
    bcs copy_data_done
    ldr r3, [r2], #4
    str r3, [r0], #4
    b copy_data_loop
copy_data_done:

    /* zero .bss (_sbss.._ebss) */
    ldr r0, =_sbss
    ldr r1, =_ebss
    movs r2, #0
zero_bss_loop:
    cmp r0, r1
    bcs zero_bss_done
    str r2, [r0], #4
    b zero_bss_loop
zero_bss_done:

    bl main
    b .                           /* main 返回后死循环 */
    .size Reset_Handler, . - Reset_Handler

/* ---------------- 所有异常/中断默认实现：死循环 ---------------- */
    .section .text.Default_Handler,"ax",%progbits
    .type Default_Handler, %function
Default_Handler:
    b Default_Handler
    .size Default_Handler, . - Default_Handler

    .macro def_weak name
    .weak \name
    .thumb_set \name, Default_Handler
    .endm

    def_weak NMI_Handler
    def_weak HardFault_Handler
    def_weak MemManage_Handler
    def_weak BusFault_Handler
    def_weak UsageFault_Handler
    def_weak SVC_Handler
    def_weak DebugMon_Handler
    def_weak PendSV_Handler
    def_weak SysTick_Handler

    def_weak WWDG_IRQHandler
    def_weak PVD_IRQHandler
    def_weak TAMP_STAMP_IRQHandler
    def_weak RTC_WKUP_IRQHandler
    def_weak FLASH_IRQHandler
    def_weak RCC_IRQHandler
    def_weak EXTI0_IRQHandler
    def_weak EXTI1_IRQHandler
    def_weak EXTI2_IRQHandler
    def_weak EXTI3_IRQHandler
    def_weak EXTI4_IRQHandler
    def_weak DMA1_Stream0_IRQHandler
    def_weak DMA1_Stream1_IRQHandler
    def_weak DMA1_Stream2_IRQHandler
    def_weak DMA1_Stream3_IRQHandler
    def_weak DMA1_Stream4_IRQHandler
    def_weak DMA1_Stream5_IRQHandler
    def_weak DMA1_Stream6_IRQHandler
    def_weak ADC_IRQHandler
    def_weak CAN1_TX_IRQHandler
    def_weak CAN1_RX0_IRQHandler
    def_weak CAN1_RX1_IRQHandler
    def_weak CAN1_SCE_IRQHandler
    def_weak EXTI9_5_IRQHandler
    def_weak TIM1_BRK_TIM9_IRQHandler
    def_weak TIM1_UP_TIM10_IRQHandler
    def_weak TIM1_TRG_COM_TIM11_IRQHandler
    def_weak TIM1_CC_IRQHandler
    def_weak TIM2_IRQHandler
    def_weak TIM3_IRQHandler
    def_weak TIM4_IRQHandler
    def_weak I2C1_EV_IRQHandler
    def_weak I2C1_ER_IRQHandler
    def_weak I2C2_EV_IRQHandler
    def_weak I2C2_ER_IRQHandler
    def_weak SPI1_IRQHandler
    def_weak SPI2_IRQHandler
    def_weak USART1_IRQHandler
    def_weak USART2_IRQHandler
    def_weak USART3_IRQHandler
    def_weak EXTI15_10_IRQHandler
    def_weak RTC_Alarm_IRQHandler
    def_weak OTG_FS_WKUP_IRQHandler
    def_weak TIM8_BRK_TIM12_IRQHandler
    def_weak TIM8_UP_TIM13_IRQHandler
    def_weak TIM8_TRG_COM_TIM14_IRQHandler
    def_weak TIM8_CC_IRQHandler
    def_weak DMA1_Stream7_IRQHandler
    def_weak FSMC_IRQHandler
    def_weak SDIO_IRQHandler
    def_weak TIM5_IRQHandler
    def_weak SPI3_IRQHandler
    def_weak UART4_IRQHandler
    def_weak UART5_IRQHandler
    def_weak TIM6_DAC_IRQHandler
    def_weak TIM7_IRQHandler
    def_weak DMA2_Stream0_IRQHandler
    def_weak DMA2_Stream1_IRQHandler
    def_weak DMA2_Stream2_IRQHandler
    def_weak DMA2_Stream3_IRQHandler
    def_weak DMA2_Stream4_IRQHandler
    def_weak ETH_IRQHandler
    def_weak ETH_WKUP_IRQHandler
    def_weak CAN2_TX_IRQHandler
    def_weak CAN2_RX0_IRQHandler
    def_weak CAN2_RX1_IRQHandler
    def_weak CAN2_SCE_IRQHandler
    def_weak OTG_FS_IRQHandler
    def_weak DMA2_Stream5_IRQHandler
    def_weak DMA2_Stream6_IRQHandler
    def_weak DMA2_Stream7_IRQHandler
    def_weak USART6_IRQHandler
    def_weak I2C3_EV_IRQHandler
    def_weak I2C3_ER_IRQHandler
    def_weak OTG_HS_EP1_OUT_IRQHandler
    def_weak OTG_HS_EP1_IN_IRQHandler
    def_weak OTG_HS_WKUP_IRQHandler
    def_weak OTG_HS_IRQHandler
    def_weak DCMI_IRQHandler
    def_weak CRYP_IRQHandler
    def_weak HASH_RNG_IRQHandler
    def_weak FPU_IRQHandler
