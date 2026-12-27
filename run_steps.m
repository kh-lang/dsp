% 一次生成 Step01～06 的 Figure 1～8。音源在 experiment_source.m 选择。
step01_voice
step02_noise
step05_compare   % 自动调用 Step04 和 Step03
step06_sweep     % 独立复算同一组基准，生成信噪比曲线
fprintf('%s实验完成。结果目录 %s\n',cfg.label,cfg.folder);
