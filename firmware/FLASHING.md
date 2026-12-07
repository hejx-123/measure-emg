# 烧录单通道 1 kHz 采集程序

此目录的 `measure_emg_1khz.hex` 已在 STM32F103C8T6 肌电采集板上通过烧录、校验和串口测试。对方仅需烧录时，发送这个 HEX 和本说明即可；需要修改源码时，发送整个仓库。

## 适用板子

适用于相同设计、相同接线的 STM32F103C8T6 采集板。PA1 为 ADC 模拟输入，PA9 为 USART1 TX，PA10 为 RX。采样为单通道、标称 1 kHz。

## ST-Link 与 STM32CubeProgrammer

1. 给目标板正常供电。连接 SWDIO→PA13、SWCLK→PA14、GND→GND；如探针有 VTref，连接目标板 3.3 V 电压参考。按照目标板和探针标注接线。
2. 打开 STM32CubeProgrammer，选择 ST-LINK，端口选择 SWD，点击 Connect，确认识别到目标器件。
3. 打开 Erasing & Programming，选择 `measure_emg_1khz.hex`，勾选 Verify programming，点击 Start Programming。
4. 下载、校验成功后复位运行，或重新上电。正常从 Flash 启动时 BOOT0 为低电平。HEX 自带起始地址 `0x08000000`。
5. 串口使用 115200 bit/s、8 位数据位、1 位停止位、无校验、无流控。选择电脑实际分配的 COM 口，VOFA+ 的数据引擎选择 FireWater，每行一个十进制原始值，以 LF 换行。预期每秒约 1000 行。

本次测试使用 STM32CubeProgrammer 2.23.0。程序本身由 Arm GNU GCC 14.3.1 构建；如果使用此 HEX，接收方不需要安装编译工具。

## 校验文件

在 PowerShell 中执行：

```powershell
Get-FileHash .\measure_emg_1khz.hex -Algorithm SHA256
```

应为：`85af75c49548d9bd4e8ab7869a3241545530dcddf771aa3ed04275920d4f7308`。
