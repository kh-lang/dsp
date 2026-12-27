# dsp

数字信号处理课程设计，使用 MATLAB 比较 FIR、IIR 滤波器对高斯白噪声和单频干扰的抑制效果。

## 快速运行

已在 MATLAB R2025b 和 Signal Processing Toolbox 环境测试。将 MATLAB 当前文件夹切换到仓库根目录，运行

```matlab
step07_gui
```

界面可直接选择钢琴音乐、普通话或导入 WAV。默认对比模式对白噪声使用低通，对单频干扰使用带阻。也可单独选择巴特沃斯低通、FIR 低通、卡尔曼滤波或可调截止频率的高通和低通。界面调用 `dsp_trial.m`，无需先生成实验缓存。

## 复现实验

1. `step01_voice.m` 查看原始波形和频谱。可选的 demo 模式需要本机安装对应的 DSP System Toolbox 示例音频。
2. `step02_noise.m` 默认读取音乐样本，生成 `audio/noisy_data.mat`。首次运行后续脚本前需执行这一步。
3. `step03_fir.m` 和 `step04_iir.m` 设计滤波器、补偿延时并计算信噪比。
4. `step05_compare.m` 比较阶数、耗时、原声变化与残余噪声，输出 `step05_results.csv`。
5. `step06_sweep.m` 在 0 至 45 dB 范围内逐级改变输入信噪比，输出 `step06_results.csv`。

Step01 的音源选择与 Step02 独立。要用普通话进行批量实验，请在 Step02 中把 music.wav 换为下方普通话文件名并重新运行 Step02。

## 样本来源

- `audio/music.wav` 为本项目生成的原创器乐片段，9 秒，48 kHz。
- `audio/aishell-BAC009S0724W0121.wav` 为 [WeNet 测试资源中的 AISHELL 普通话样本](https://github.com/wenet-e2e/wenet/blob/main/test/resources/aishell-BAC009S0724W0121.wav)，16 kHz。
