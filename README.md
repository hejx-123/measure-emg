# measure_emg

基于 STM32F103C8T6 的单通道肌电采集程序。ADC1 通道 1（PA1）由 TIM2_CC2 按标称 1 kHz 触发，数据通过 USART1 输出，可由第三方软件 VOFA+ 1.3.10 的 FireWater 引擎接收和显示。

程序使用循环 DMA 传输采样数据，采集完成回调将样本存入队列，主循环负责串口发送。

## 直接烧录

同款 STM32F103C8T6、相同引脚连接的采集板，可以直接下载已验证的 [measure_emg_1khz.hex](firmware/measure_emg_1khz.hex)，无需重新编译。完整步骤见 [烧录说明](firmware/FLASHING.md)。

1. 给目标板正常供电，连接 ST-Link 的 SWDIO（PA13）、SWCLK（PA14）和 GND；如探针要求 VTref，接目标板 3.3 V 电压参考。
2. 打开 STM32CubeProgrammer，选择 ST-LINK、SWD，点击 Connect。
3. 在 Erasing & Programming 中选择 HEX，勾选 Verify programming 并烧录。
4. 校验成功后复位运行。HEX 已包含 Flash 地址 `0x08000000`。

## 数据接口

| 项目 | 配置 |
| --- | --- |
| ADC 输入 | PA1 / ADC1_IN1，单通道、12 位 |
| 标称采样频率 | 1 kHz；TIM2 时钟 64 MHz，PSC=63，ARR=999 |
| 串口发送 / 接收 | USART1：PA9 / PA10 |
| 串口参数 | 115200 bit/s，8N1，无流控 |
| 数据格式 | 每行一个十进制 ADC 原始值，LF（0x0A）结束 |
| 上位机 | VOFA+ 1.3.10，FireWater 引擎 |

例如 `2048` 后接一个换行符，代表一个采样值。使用 HC-05 透传时需让模块串口参数与程序一致，也可通过 TTL 转 USB 串口适配器连接计算机。

## 工程与构建

- [采集源码](measure_emg/Core/Src/main.c)、[ADC 配置](measure_emg/Core/Src/adc.c)、[CubeMX 配置](measure_emg/measure_emg.ioc)。
- Keil 工程入口：[measure_emg.uvprojx](measure_emg/MDK-ARM/measure_emg.uvprojx)，配置为 ARM Compiler 5。仓库提供的 HEX 使用下述 GNU 工具链构建，未进行 Keil 编译验证。
- 已验证构建：Windows PowerShell、Arm GNU GCC 14.3.1，使用项目自带 CMSIS GCC 启动代码，64 KiB Flash、20 KiB RAM。

在仓库根目录执行：

```powershell
.\measure_emg\GCC\build.ps1
```

脚本自动查找工具链，也可通过 `-ToolchainBin '工具链bin目录'` 指定。输出在 `measure_emg/GCC/build/`。`firmware/` 中的 HEX 是本次已在板上验证的镜像；源码修改后的构建输出需要重新验证。

## 验证

提供的 HEX 已通过 STM32CubeProgrammer 写入校验，串口实测接收速率约为 1000 条/秒，测试期间队列丢样与串口发送错误计数均为 0。程序使用内部 HSI 时钟，采样频率为标称值。

预编译 HEX 的 SHA256：

```text
85af75c49548d9bd4e8ab7869a3241545530dcddf771aa3ed04275920d4f7308
```
